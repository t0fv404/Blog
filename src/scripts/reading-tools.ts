import { animateScrollTo, jumpToAnchor } from "./anchor-scroll";
import { qs, qsa } from "./dom";

let unmount: (() => void) | undefined;
document.addEventListener("astro:before-swap", () => unmount?.());

export function mountReadingTools() {
  const article = qs<HTMLElement>("[data-article]");
  const tools = qs<HTMLElement>("[data-reading-tools]");
  if (!article || !tools || tools.dataset.readingBound) return;
  const button = qs<HTMLButtonElement>("[data-reading-toggle]", tools);
  const panel = qs<HTMLElement>("[data-heading-panel]", tools);
  if (!button || !panel) return;

  tools.dataset.readingBound = "true";
  const controller = new AbortController();
  const { signal } = controller;
  const ring = qs<SVGCircleElement>(".progress-ring-value", tools);
  const length = ring?.getTotalLength() ?? 0;
  if (ring) ring.style.strokeDasharray = String(length);
  let start = 0, distance = 0;
  const update = () => {
    const progress = distance > 0 ? Math.min(1, Math.max(0, (scrollY - start) / distance)) : 0;
    if (ring) ring.style.strokeDashoffset = String(length * (1 - progress));
  };
  const measure = () => {
    const travel = article.offsetHeight - innerHeight;
    start = travel > 0 ? article.getBoundingClientRect().top + scrollY : 0;
    distance = travel > 0 ? travel : document.documentElement.scrollHeight - innerHeight;
    update();
  };
  const sizeObserver = typeof ResizeObserver === "undefined" ? undefined : new ResizeObserver(measure);
  sizeObserver?.observe(article);
  addEventListener("resize", measure, { signal });
  addEventListener("scroll", update, { passive: true, signal });
  measure();

  let watch: IntersectionObserver | undefined;
  let active: HTMLAnchorElement | undefined;
  let openBranches: HTMLDetailsElement[] = [];
  const trackHeadings = () => {
    const links = new Map(qsa<HTMLAnchorElement>("[data-heading-target]", panel).map(link => [link.dataset.headingTarget, link]));
    const current = (heading: Element) => {
      const link = links.get(heading.id);
      if (!link || link === active) return;
      active?.removeAttribute("aria-current");
      active?.parentElement?.classList.remove("is-current");
      active = link;
      active.setAttribute("aria-current", "location");
      active.parentElement?.classList.add("is-current");
      const next: HTMLDetailsElement[] = [];
      for (let details = link.closest<HTMLDetailsElement>("details.fold"); details;
        details = details.parentElement?.closest<HTMLDetailsElement>("details.fold") ?? null) next.push(details);
      for (const branch of openBranches) if (!next.includes(branch)) branch.open = false;
      for (const branch of next) branch.open = true;
      openBranches = next;
    };
    const headings = [...links.keys()].map(id => id && document.getElementById(id)).filter((el): el is HTMLElement => !!el);
    const initial = headings.findLast(heading => heading.getBoundingClientRect().top <= innerHeight * 0.3) ?? headings[0];
    if (initial) current(initial);
    if ("IntersectionObserver" in window) {
      watch = new IntersectionObserver(entries => {
        for (const entry of entries) if (entry.isIntersecting) current(entry.target);
      }, { rootMargin: "-15% 0px -70% 0px" });
      headings.forEach(heading => watch?.observe(heading));
    }
  };
  const setOpen = (open: boolean) => {
    panel.classList.toggle("is-open", open);
    panel.inert = !open;
    button.setAttribute("aria-expanded", String(open));
    button.setAttribute("aria-label", open ? "关闭页面目录" : "打开页面目录");
    if (open) trackHeadings();
    else { watch?.disconnect(); watch = undefined; }
  };
  button.addEventListener("click", () => setOpen(panel.inert), { signal });
  qs("[data-page-jump]", tools)?.addEventListener("click", () => animateScrollTo(0), { signal });
  const close = () => { setOpen(false); button.focus({ preventScroll: true }); };
  document.addEventListener("keydown", event => {
    if (event.key === "Escape" && !panel.inert && !event.defaultPrevented) close();
  }, { signal });
  panel.addEventListener("click", event => {
    if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
    const link = event.target instanceof Element && event.target.closest<HTMLAnchorElement>("[data-heading-target]");
    if (!link) return;
    const target = document.getElementById(link.dataset.headingTarget ?? "");
    if (!target) return;
    event.preventDefault();
    close();
    jumpToAnchor(target, link.hash);
  }, { signal });
  unmount = () => { controller.abort(); sizeObserver?.disconnect(); watch?.disconnect(); };
}
