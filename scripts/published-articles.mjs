import { existsSync } from "node:fs";
import { readdir, readFile } from "node:fs/promises";
import { join, sep } from "node:path";
import { readMetadata, isValidDate } from "../src/lib/frontmatter.mjs";

const virtualId = "virtual:published-articles";
const resolvedId = `\0${virtualId}`;

export function publishedArticles(root) {
  let server;
  const refresh = () => {
    const module = server?.moduleGraph.getModuleById(resolvedId);
    if (module) server.moduleGraph.invalidateModule(module);
    server?.ws.send({ type: "full-reload" });
  };
  return {
    name: "published-articles",
    resolveId(id) { return id === virtualId ? resolvedId : undefined; },
    async load(id) {
      if (id !== resolvedId) return;
      const directory = join(root, "content/posts");
      if (!existsSync(directory)) return "export const articles = {};";
      const entries = [];
      for (const file of await readdir(directory, { recursive: true })) {
        if (!file.replaceAll(sep, "/").endsWith("/index.typ")) continue;
        const absolute = join(directory, file);
        const fields = readMetadata(await readFile(absolute, "utf8"));
        if (!isValidDate(fields.get("date"))) continue;
        const key = `/content/posts/${file.replaceAll(sep, "/")}`;
        entries.push(`  ${JSON.stringify(key)}: () => import(${JSON.stringify(absolute.replaceAll(sep, "/"))}),`);
      }
      return `export const articles = {\n${entries.join("\n")}\n};\n`;
    },
    configureServer(devServer) {
      server = devServer;
      devServer.watcher.on("add", refresh);
      devServer.watcher.on("change", refresh);
      devServer.watcher.on("unlink", refresh);
    },
  };
}
