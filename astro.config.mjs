import { defineConfig } from "astro/config";
import { blog } from "./site.config.mjs";

export default defineConfig({
  site: blog.url,
  output: "static",
  prefetch: false,
  integrations: [{
    name: "blog-typst-assets",
    hooks: {
      // Astro excludes underscore-prefixed files from file-based routing.
      "astro:config:setup": ({ injectRoute }) => injectRoute({
        pattern: "/_typst/[asset]",
        entrypoint: "./src/lib/typst-asset-route.ts",
      }),
    },
  }],
  vite: {
    // Pre-bundle the lazy renderer before a page asks for it, so visiting
    // the first diagram doesn't invalidate Vite's dependency URLs mid-load.
    optimizeDeps: { include: ["mermaid"] },
  },
});
