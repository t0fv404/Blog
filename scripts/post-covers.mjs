// Cover images are looked up in a generated virtual module instead of a
// `import.meta.glob("/content/posts/**\/*.{jpg,...}")` map.
//
// A non-eager glob compiles to a `path -> () => import(path)` map whose keys are
// only known at runtime, so Vite cannot tree-shake it: every matched file is
// emitted as a build asset. On this blog that meant an unreferenced second copy
// of every image under content/posts in dist/_astro. Here only the files a post
// actually declares as `cover:` are imported, so nothing else is emitted.
import { existsSync } from "node:fs";
import { readFile, readdir } from "node:fs/promises";
import { join, relative, sep } from "node:path";
import { fileURLToPath } from "node:url";
import { isValidDate, readMetadata } from "../src/lib/frontmatter.mjs";

const virtualId = "virtual:blog-covers";
const resolvedId = `\0${virtualId}`;
const postsDir = "content/posts";
const origin = "https://blog.invalid";

export function postCovers() {
  let root;
  return {
    name: "blog-post-covers",
    hooks: {
      "astro:config:setup": ({ config, updateConfig }) => {
        root = fileURLToPath(config.root);
        updateConfig({ vite: { plugins: [coversPlugin(() => root)] } });
      },
    },
  };
}

function coversPlugin(root) {
  // The module keys are what PostCover.astro looks up: "/content" plus the
  // decoded pathname the post's cover resolves to.
  async function collect() {
    const directory = join(root(), postsDir);
    const covers = new Set();
    if (!existsSync(directory)) return covers;

    for (const file of await readdir(directory, { recursive: true })) {
      if (!file.endsWith("index.typ")) continue;
      const source = join(directory, file);
      const fields = readMetadata(await readFile(source, "utf8"));
      if (!isValidDate(fields.get("date"))) continue;
      const declared = fields.get("cover");
      if (!declared?.trim()) continue;

      const slug = relative(directory, source).split(sep).slice(0, -1).join("/");
      let url;
      try {
        url = new URL(declared, `${origin}/posts/${slug}/`);
      } catch {
        continue;
      }
      // Remote covers are left to PostCover's plain <img> fallback.
      if (url.origin !== origin) continue;

      let pathname;
      try {
        pathname = decodeURIComponent(url.pathname);
      } catch {
        continue;
      }
      if (!existsSync(join(root(), "content", pathname))) continue;
      covers.add(`/content${pathname}`);
    }
    return covers;
  }

  return {
    name: "blog-post-covers",
    enforce: "pre",
    resolveId(id) {
      return id === virtualId ? resolvedId : undefined;
    },
    async load(id) {
      if (id !== resolvedId) return;
      const imports = [];
      const entries = [];
      let index = 0;
      for (const specifier of await collect()) {
        const local = `cover${index++}`;
        imports.push(`import ${local} from ${JSON.stringify(specifier)};`);
        entries.push(`  ${JSON.stringify(specifier)}: ${local},`);
      }
      return `${imports.join("\n")}\nexport default {\n${entries.join("\n")}\n};\n`;
    },
    configureServer(server) {
      // Development only: a new or changed `cover:` line must rebuild the map.
      const refresh = (file) => {
        const path = file.replaceAll(sep, "/");
        if (!path.endsWith("index.typ") || !path.startsWith(root().replaceAll(sep, "/") + "/")) return;
        const module = server.moduleGraph.getModuleById(resolvedId);
        if (module) server.moduleGraph.invalidateModule(module);
        server.ws.send({ type: "full-reload" });
      };
      server.watcher.on("add", refresh);
      server.watcher.on("change", refresh);
      server.watcher.on("unlink", refresh);
    },
  };
}
