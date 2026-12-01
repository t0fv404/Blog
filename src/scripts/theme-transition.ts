import { qs } from "./dom";

const root = document.documentElement;
const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)");
let themeTransition: ViewTransition | undefined;

export function syncThemeButton() {
  const dark = root.dataset.theme === "dark";
  const button = qs<HTMLButtonElement>("[data-theme-toggle]");
  button?.setAttribute("aria-label", dark ? "切换到浅色模式" : "切换到深色模式");
  button?.setAttribute("aria-pressed", String(dark));
}

document.addEventListener("click", (event) => {
  const button = event.target instanceof Element && event.target.closest("[data-theme-toggle]");
  if (!button || root.hasAttribute("data-astro-transition") || themeTransition) return;
  const next = root.dataset.theme === "dark" ? "light" : "dark";
  const apply = () => {
    root.dataset.theme = next;
    try { sessionStorage.setItem("theme-preference", next); } catch {}
    syncThemeButton();
  };
  const refreshAfterTheme = () => document.dispatchEvent(new Event("blog:theme-change"));
  if (reducedMotion.matches || !document.startViewTransition) {
    apply();
    refreshAfterTheme();
    return;
  }

  const rect = button.getBoundingClientRect();
  const x = rect.left + rect.width / 2;
  const y = rect.top + rect.height / 2;
  const radius = Math.hypot(Math.max(x, innerWidth - x), Math.max(y, innerHeight - y)) + 2;
  root.style.setProperty("--theme-origin-x", `${x}px`);
  root.style.setProperty("--theme-origin-y", `${y}px`);
  root.style.setProperty("--theme-radius", `${radius}px`);
  root.dataset.themeTransition = "";

  const cleanup = () => {
    themeTransition = undefined;
    delete root.dataset.themeTransition;
    for (const property of ["--theme-origin-x", "--theme-origin-y", "--theme-radius"]) root.style.removeProperty(property);
  };
  try {
    themeTransition = document.startViewTransition(apply);
    void themeTransition.ready.catch(() => {}); // Navigation can skip the reveal before it starts.
    void themeTransition.finished.then(() => {
      refreshAfterTheme();
      cleanup();
    }, cleanup);
  } catch {
    cleanup();
    apply();
  }
});

export async function finishThemeTransition() {
  if (!themeTransition) return;
  themeTransition.skipTransition();
  await themeTransition.finished.catch(() => {});
}
