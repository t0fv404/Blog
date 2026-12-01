import { qs, qsa } from "../dom";

let footnotePreviewCleanup: (() => void) | undefined;

export function mountFootnotePreviews(article: HTMLElement, first?: HTMLAnchorElement) {
  const refs = qsa<HTMLAnchorElement>(".footnote-ref-link", article);
  if (!refs.length) return;

  const controller = new AbortController();
  const { signal } = controller;
  const preview = document.createElement("aside");
  preview.className = "article-body footnote-preview";
  preview.setAttribute("aria-label", "脚注预览");
  preview.inert = true;
  document.body.append(preview);
  let activeRef: HTMLAnchorElement | undefined;
  let hideTimer: number | undefined;
  const cancelHide = () => window.clearTimeout(hideTimer);
  const close = () => {
    cancelHide();
    activeRef = undefined;
    preview.inert = true;
    preview.classList.remove("is-open");
  };
  const scheduleHide = () => {
    cancelHide();
    hideTimer = window.setTimeout(() => {
      if (!activeRef?.matches(":hover, :focus-visible") && !preview.matches(":hover, :focus-within")) close();
    }, 140);
  };
  const position = () => {
    if (!activeRef) return;
    const ref = activeRef.getBoundingClientRect();
    if (ref.bottom <= 0 || ref.top >= innerHeight) { close(); return; }
    const width = preview.offsetWidth;
    const height = preview.offsetHeight;
    const edge = 12;
    const gap = 7;
    const above = ref.bottom + gap + height > innerHeight - edge && ref.top - gap >= height + edge;
    const top = above ? ref.top - gap - height : ref.bottom + gap;
    preview.style.left = `${Math.max(edge, Math.min(ref.left, innerWidth - width - edge))}px`;
    preview.style.top = `${Math.max(edge, Math.min(top, innerHeight - height - edge))}px`;
    preview.style.setProperty("--footnote-shift", above ? "0.3rem" : "-0.3rem");
  };
  const observer = new ResizeObserver(position);
  observer.observe(preview);
  window.addEventListener("resize", position, { signal });
  window.addEventListener("scroll", position, { passive: true, signal });
  preview.addEventListener("pointerenter", cancelHide, { signal });
  preview.addEventListener("pointerleave", scheduleHide, { signal });
  preview.addEventListener("focusin", cancelHide, { signal });
  preview.addEventListener("focusout", scheduleHide, { signal });
  preview.addEventListener("click", (event) => {
    if (event.target instanceof Element && event.target.closest("a")) close();
  }, { signal });
  document.addEventListener("keydown", (event) => {
    if (event.key === "Escape" && activeRef) close();
  }, { signal });

  for (const ref of refs) {
    const id = ref.hash.slice(1);
    const note = id && qs<HTMLElement>(`#${CSS.escape(id)} > .footnote-body`, article);
    if (!note) continue;
    const show = () => {
      cancelHide();
      if (activeRef === ref) return;
      activeRef = ref;
      const content = note.cloneNode(true) as HTMLElement;
      qsa("[id]", content).forEach((node) => node.removeAttribute("id"));
      preview.replaceChildren(content);
      position();
      if (!activeRef) return;
      preview.inert = false;
      preview.classList.add("is-open");
    };
    if (ref === first) show();
    ref.addEventListener("pointerenter", (event) => { if (event.pointerType !== "touch") show(); }, { signal });
    ref.addEventListener("pointerleave", scheduleHide, { signal });
    ref.addEventListener("focus", () => { if (ref.matches(":focus-visible")) show(); }, { signal });
    ref.addEventListener("blur", scheduleHide, { signal });
    ref.addEventListener("click", close, { signal });
  }
  footnotePreviewCleanup = () => {
    cancelHide();
    observer.disconnect();
    controller.abort();
    preview.remove();
  };
}

document.addEventListener("astro:before-swap", () => {
  footnotePreviewCleanup?.();
  footnotePreviewCleanup = undefined;
});
