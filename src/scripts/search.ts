import { qs } from "./dom";

interface Hit {
  url: string;
  title?: string;
  description?: string;
  category?: string;
  date?: string;
  content?: string;
  excerpt?: string;
  meta?: { title?: string };
}
interface Pagefind {
  init(): Promise<void>;
  search(query: string): Promise<{ results: { data(): Promise<Hit> }[] }>;
}

const base = new URL(import.meta.env.BASE_URL, location.origin);
let pagefind: Promise<Pagefind> | undefined;
let fallback: Promise<Hit[]> | undefined;
let listeners: AbortController | undefined;
document.addEventListener("astro:before-swap", () => listeners?.abort());

function highlighted(container: HTMLElement, parts: string[]) {
  parts.forEach((part, index) => {
    if (index % 2) {
      const mark = document.createElement("mark");
      mark.textContent = part;
      container.append(mark);
    } else container.append(part);
  });
}

// Pagefind excerpts have escaped text and <mark> boundaries, not arbitrary HTML.
const entities: Record<string, string> = { amp: "&", lt: "<", gt: ">", quot: '"', apos: "'", "#39": "'", "#x27": "'" };
function excerptParts(excerpt: string) {
  return excerpt.split(/<\/?mark>/gi).map(part => part.replace(/&(amp|lt|gt|quot|apos|#39|#x27);/gi, (match, key) => entities[key.toLowerCase()] ?? match));
}

function loadPagefind() {
  const url = new URL("pagefind/pagefind.js", base).href;
  return pagefind ??= (import(/* @vite-ignore */ url) as Promise<Pagefind>).then(async index => {
    await index.init();
    return index;
  }).catch(error => {
    pagefind = undefined;
    throw error;
  });
}

async function findHits(query: string, terms: string[]) {
  if (import.meta.env.DEV) {
    fallback ??= fetch(new URL("search-index.json", base)).then(response => response.ok ? response.json() : []).catch(() => []);
    const words = terms.map(term => term.toLowerCase());
    return (await fallback).filter(({ title, description, date, category, content }) => {
      const searchable = [title, description, date, category, content].join(" ").toLowerCase();
      return words.every(word => searchable.includes(word));
    }).slice(0, 20);
  }
  const index = await loadPagefind();
  const { results } = await index.search(query);
  return await Promise.all(results.slice(0, 20).map(result => result.data()));
}

function fallbackExcerpt(hit: Hit, terms: string[]) {
  const content = hit.content?.replace(/\s+/g, " ") ?? "";
  const i = content.toLowerCase().indexOf(terms[0].toLowerCase());
  if (i < 0) return hit.description || [hit.category, hit.date].filter(Boolean).join(" · ");
  const start = Math.max(0, i - 65);
  return `${start ? "…" : ""}${content.slice(start, start + 180)}${content.length > start + 180 ? "…" : ""}`;
}

export function mountSearch(box: HTMLFormElement) {
  const input = qs<HTMLInputElement>(".search-input", box);
  const results = qs<HTMLElement>(".search-results", box);
  const submit = qs<HTMLButtonElement>(".search-submit", box);
  if (!input || !results || !submit) return;
  listeners?.abort();
  listeners = new AbortController();
  const { signal } = listeners;
  let version = 0;
  const setOpen = (open: boolean) => {
    results.hidden = !open;
    submit.setAttribute("aria-expanded", String(open));
  };
  const close = () => { version++; setOpen(false); };
  const showStatus = (message: string) => {
    const status = document.createElement("span");
    status.className = "search-empty";
    status.setAttribute("role", "status");
    status.textContent = message;
    results.replaceChildren(status);
    setOpen(true);
  };
  const search = async () => {
    const query = input.value.trim();
    if (!query) { close(); return; }
    const current = ++version;
    showStatus("正在搜索…");
    const terms = query.split(/\s+/).sort((a, b) => b.length - a.length);
    const hits = await findHits(query, terms).catch(error => {
      console.error("无法载入搜索索引", error);
      return null;
    });
    if (signal.aborted || version !== current) return;
    const pattern = new RegExp(`(${terms.map(term => term.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).join("|")})`, "gi");
    const fragment = document.createDocumentFragment();
    for (const hit of hits ?? []) {
      let url: URL;
      try { url = new URL(hit.url, base); } catch { continue; }
      if (url.origin !== location.origin || !/^https?:$/.test(url.protocol)) continue;
      const link = document.createElement("a");
      link.href = url.href;
      const title = document.createElement("strong");
      highlighted(title, (hit.meta?.title || hit.title || url.pathname).split(pattern));
      const excerpt = document.createElement("small");
      highlighted(excerpt, import.meta.env.DEV
        ? fallbackExcerpt(hit, terms).split(pattern) : excerptParts(hit.excerpt ?? ""));
      link.append(title, excerpt);
      fragment.append(link);
    }
    if (!fragment.hasChildNodes()) {
      showStatus(hits ? "没有找到相关文章" : "搜索暂不可用");
      return;
    }
    results.replaceChildren(fragment);
  };
  if (!import.meta.env.DEV) {
    // Start the engine before the first keystroke, but don't fetch it for non-search users.
    box.addEventListener("focusin", () => { void loadPagefind().catch(() => {}); }, { signal });
    if (box.matches(":focus-within")) void loadPagefind().catch(() => {});
  }
  box.addEventListener("submit", event => { event.preventDefault(); void search(); }, { signal });
  input.addEventListener("input", event => { if (!(event as InputEvent).isComposing) void search(); }, { signal });
  input.addEventListener("compositionend", () => void search(), { signal });
  box.addEventListener("keydown", event => {
    if (event.key === "Escape" && !results.hidden) {
      event.preventDefault();
      close();
      input.focus();
    }
  }, { signal });
  document.addEventListener("click", event => { if (event.target instanceof Node && !box.contains(event.target)) close(); }, { signal });
  if (input.value.trim()) void search();
}
