import type { TransitionBeforePreparationEvent, TransitionBeforeSwapEvent } from "astro:transitions/client";
import { normalizePath, qs, qsa } from "./dom";
import { finishThemeTransition } from "./theme-transition";

const root = document.documentElement;
const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)");

function cardTitleFor(doc: Document, target: URL) {
  const card = qsa<HTMLAnchorElement>(".post-entry[href]", doc).find((link) => {
    const href = link.getAttribute("href");
    return href && normalizePath(new URL(href, target).pathname) === normalizePath(target.pathname);
  });
  return card?.querySelector("[data-card-title]");
}

function visibleHeader() {
  const header = qs(".site-header");
  const bounds = header?.getBoundingClientRect();
  return bounds && bounds.bottom > 0 && bounds.top < innerHeight ? header : null;
}

const navigationEffects = new WeakMap<Document, { afterSwap: () => void; cleanup: () => void }>();
let navigationId = 0;
document.addEventListener("astro:before-preparation", (event) => {
  const transition = event as TransitionBeforePreparationEvent;
  const load = transition.loader;
  transition.loader = async () => {
    await load();
    await finishThemeTransition();
    if (transition.signal.aborted || transition.defaultPrevented || reducedMotion.matches) return;

    const incoming = transition.newDocument;
    if (normalizePath(transition.from.pathname) === normalizePath(transition.to.pathname)) return;
    const native = Boolean(document.startViewTransition);
    const id = String(++navigationId);
    const markers: [Element, string][] = [];
    const mark = (element: Element | null | undefined, attribute: string) => {
      if (!element) return;
      element.setAttribute(attribute, id);
      markers.push([element, attribute]);
    };
    const oldHeader = visibleHeader();
    if (native) mark(oldHeader, "data-header-flight");

    // Pair titles only for card clicks or browser history, never nav links.
    const traversing = transition.navigationType === "traverse";
    const clickedCard = transition.sourceElement?.closest(".post-entry")?.querySelector("[data-card-title]");
    const sourceCard = clickedCard ?? (traversing ? cardTitleFor(document, transition.to) : undefined);
    const targetCard = traversing ? cardTitleFor(incoming, transition.from) : undefined;
    const oldTitle = sourceCard ?? (targetCard && qs(".article-title"));
    const newTitle = sourceCard ? qs(".article-title", incoming) : targetCard;
    if (native && oldTitle && newTitle) {
      mark(oldTitle, "data-title-flight");
      mark(newTitle, "data-title-flight");
    }
    if (sourceCard && newTitle) mark(qs(".site-main", incoming), "data-article-enter");

    const afterSwap = () => {
      // Astro has applied the destination's scroll position by this point.
      if (native || !oldHeader) mark(visibleHeader(), "data-header-flight");
    };
    const cleanup = () => {
      document.removeEventListener("astro:after-swap", afterSwap);
      for (const [element, attribute] of markers) {
        // A newer navigation may have marked the same element before this one finished.
        if (element.getAttribute(attribute) === id) element.removeAttribute(attribute);
      }
      markers.length = 0;
      navigationEffects.delete(incoming);
    };
    navigationEffects.set(incoming, { afterSwap, cleanup });
    transition.signal.addEventListener("abort", cleanup, { once: true });
  };
});

document.addEventListener("astro:before-swap", (event) => {
  const transition = event as TransitionBeforeSwapEvent;
  transition.newDocument.documentElement.dataset.theme = root.dataset.theme;
  if (normalizePath(transition.from.pathname) === normalizePath(transition.to.pathname)) {
    // A link to the current article should not animate the entire viewport.
    void transition.viewTransition.ready.catch(() => {});
    transition.viewTransition.skipTransition();
    return;
  }
  const effects = navigationEffects.get(transition.newDocument);
  if (!effects) return;
  // Another navigation can abort preparation while this snapshot is still on screen.
  // Once the swap starts, keep its styles intact until Astro finishes or skips it.
  transition.signal.removeEventListener("abort", effects.cleanup);
  document.addEventListener("astro:after-swap", effects.afterSwap, { once: true });
  void transition.viewTransition.finished.then(effects.cleanup, effects.cleanup);
});
