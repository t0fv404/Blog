import "./page-navigation";
import { qs } from "./dom";
import { mountReadingTools } from "./reading-tools";
import { setupRss } from "./rss";
import { mountSearch } from "./search";
import { syncThemeButton } from "./theme-transition";

function mountPage() {
  syncThemeButton();
  setupRss();
  mountReadingTools();
  const searchBox = qs<HTMLFormElement>("[data-search-box]");
  if (searchBox) mountSearch(searchBox);
  const article = qs<HTMLElement>("[data-article-body]:has(pre, math, figure, table, img:not(.post-cover), .footnote-ref-link)");
  if (article) {
    void import("./article/mount").then(({ mountArticleFeatures }) => {
      if (article.isConnected) mountArticleFeatures(article);
    }).catch(error => console.error("无法载入文章交互", error));
  }
}

if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", mountPage, { once: true });
else mountPage();
document.addEventListener("astro:after-swap", mountPage);
