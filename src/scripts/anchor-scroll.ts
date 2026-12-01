import { normalizePath } from "./dom";

const root = document.documentElement;
const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)");
let scrollAnimation = 0;
export function animateScrollTo(top: number) {
  cancelAnimationFrame(scrollAnimation);
  const scroller = document.scrollingElement ?? root;
  top = Math.max(0, Math.min(top, scroller.scrollHeight - scroller.clientHeight));
  const start = scrollY;
  const distance = top - start;
  if (reducedMotion.matches || Math.abs(distance) < 2) {
    scrollTo({ top, behavior: "instant" });
    return;
  }
  const duration = Math.min(220, Math.max(110, Math.abs(distance) * 0.12));
  const started = performance.now();
  const step = (now: number) => {
    const progress = Math.min(1, (now - started) / duration);
    const eased = 1 - (1 - progress) ** 3;
    scrollTo({ top: start + distance * eased, behavior: "instant" });
    if (progress < 1) scrollAnimation = requestAnimationFrame(step);
  };
  scrollAnimation = requestAnimationFrame(step);
}

export function jumpToAnchor(target: Element | undefined, hash: string) {
  for (let details = target?.closest<HTMLDetailsElement>("details:not([open])"); details;
    details = details.parentElement?.closest<HTMLDetailsElement>("details:not([open])")) {
    details.open = true;
  }
  if (hash !== location.hash) {
    history.replaceState(history.state, "", `${location.pathname}${location.search}${hash}`);
  }
  const padding = parseFloat(getComputedStyle(root).scrollPaddingTop) || 0;
  animateScrollTo(target ? target.getBoundingClientRect().top + scrollY - padding : 0);
}

// Run before Astro's router handles the link. Only intercept hits within the
// current article, including annotated links copied into the footnote popup.
document.addEventListener("click", (event) => {
  if (event.defaultPrevented || event.button !== 0 || event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
  const link = event.target instanceof Element && event.target.closest<HTMLAnchorElement>("a[href]");
  if (!link || !link.closest("[data-article-body], .footnote-preview") || link.hasAttribute("download") ||
      link.hasAttribute("data-astro-reload") || (link.target && link.target.toLowerCase() !== "_self")) return;

  let url: URL;
  try { url = new URL(link.href); } catch { return; }
  if (url.origin !== location.origin || normalizePath(url.pathname) !== normalizePath(location.pathname) || url.search !== location.search) return;

  let target: Element | undefined;
  if (url.hash) {
    let id: string;
    try { id = decodeURIComponent(url.hash.slice(1)); } catch { return; }
    target = document.getElementById(id) ?? document.getElementsByName(id)[0];
    if (!target && id.toLowerCase() !== "top") return;
  }
  event.preventDefault();
  jumpToAnchor(target, url.hash);
  if (target instanceof HTMLElement) {
    if (target.tabIndex < 0 && !target.hasAttribute("tabindex")) {
      target.tabIndex = -1;
      target.addEventListener("blur", () => target.removeAttribute("tabindex"), { once: true });
    }
    target.focus({ preventScroll: true });
  }
}, { capture: true });

document.addEventListener("astro:before-swap", () => cancelAnimationFrame(scrollAnimation));
