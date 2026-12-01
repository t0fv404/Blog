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

const navigationCleanup = new WeakMap<Document, () => void>();
document.addEventListener("astro:before-preparation", (event) => {
  const transition = event as TransitionBeforePreparationEvent;
  const load = transition.loader;
  transition.loader = async () => {
    await load();
    await finishThemeTransition();
    if (transition.signal.aborted || transition.defaultPrevented || reducedMotion.matches || !document.startViewTransition) return;

    const incoming = transition.newDocument;
    if (transition.from.pathname === transition.to.pathname) return;
    const markers: Element[] = [];
    const markTitle = (element: Element | null | undefined) => {
      if (!element) return;
      element.setAttribute("data-title-flight", "");
      markers.push(element);
    };

    // Pair titles only for card clicks or browser history, never nav links.
    const traversing = transition.navigationType === "traverse";
    const clickedCard = transition.sourceElement?.closest(".post-entry")?.querySelector("[data-card-title]");
    const sourceCard = clickedCard ?? (traversing ? cardTitleFor(document, transition.to) : undefined);
    const targetCard = traversing ? cardTitleFor(incoming, transition.from) : undefined;
    const oldTitle = sourceCard ?? (targetCard && qs(".article-title"));
    const newTitle = sourceCard ? qs(".article-title", incoming) : targetCard;
    if (oldTitle && newTitle) {
      markTitle(oldTitle);
      markTitle(newTitle);
    }

    const cleanup = () => {
      for (const element of markers) element.removeAttribute("data-title-flight");
    };
    navigationCleanup.set(incoming, cleanup);
    transition.signal.addEventListener("abort", cleanup, { once: true });
  };
});

document.addEventListener("astro:before-swap", (event) => {
  const transition = event as TransitionBeforeSwapEvent;
  transition.newDocument.documentElement.dataset.theme = root.dataset.theme;
  const cleanup = navigationCleanup.get(transition.newDocument);
  if (cleanup) void transition.viewTransition.finished.then(cleanup, cleanup);
});
