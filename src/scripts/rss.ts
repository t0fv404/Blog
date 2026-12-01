import { copyText, qs } from "./dom";

export function setupRss() {
  const button = qs<HTMLButtonElement>("[data-rss-copy]");
  if (button?.dataset.bound) return;
  if (!button) return;
  button.dataset.bound = "true";
  button.addEventListener("click", async () => {
    try {
      await copyText(new URL(button.dataset.copyValue || "/rss.xml", location.origin).href);
      button.classList.add("is-copied");
      button.setAttribute("aria-label", "RSS 地址已复制");
      setTimeout(() => {
        button.classList.remove("is-copied");
        button.setAttribute("aria-label", "复制 RSS 地址");
      }, 1600);
    } catch {
      button.setAttribute("aria-label", "无法复制 RSS 地址");
      setTimeout(() => button.setAttribute("aria-label", "复制 RSS 地址"), 1600);
    }
  });
}
