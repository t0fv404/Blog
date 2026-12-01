import { defineConfig } from "astro/config";
import { fileURLToPath } from "node:url";
import { blog } from "./site.config.mjs";
import { postCovers } from "./scripts/post-covers.mjs";
import { publishedArticles } from "./scripts/published-articles.mjs";
import { typstHtml } from "./scripts/typst-html.mjs";

export default defineConfig({
  site: blog.url,
  output: "static",
  prefetch: false,
  integrations: [
    typstHtml(fileURLToPath(new URL("./content/", import.meta.url))),
    postCovers(),
  ],
  vite: {
    // Pre-bundle the lazy renderer before a page asks for it, so visiting
    // the first diagram doesn't invalidate Vite's dependency URLs mid-load.
    optimizeDeps: { include: ["mermaid"] },
    plugins: [publishedArticles(fileURLToPath(new URL(".", import.meta.url)))]
  },
});
