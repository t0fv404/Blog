import { glob, mkdir, readFile, stat } from "node:fs/promises";
import { isAbsolute, join, relative, sep } from "node:path";
import { fileURLToPath } from "node:url";
import { NodeCompiler, type NodeError } from "@myriaddreamin/typst-ts-node-compiler";
import type { Loader } from "astro/loaders";
import { z } from "astro/zod";
import { load } from "cheerio";
import { cacheTypstImages } from "./typst-assets";
import { prepareTypstPage } from "./typst-page";

const entryMetadata = z.object({
  description: z.string().default(""),
  category: z.string().nullish(),
  pin: z.boolean().default(false),
  date: z.iso.date().nullish(),
  modified: z.iso.date().nullish(),
  cover: z.string().nullish(),
  coverAlt: z.string().default(""),
});
const posix = (path: string) => path.split(sep).join("/");
const outside = (path: string) => path === ".." || path.startsWith(`..${sep}`) || isAbsolute(path);
const siteOrigin = "https://blog.invalid";

async function coverFor(workspace: string, id: string, declared: string | null | undefined, alt: string) {
  if (!declared?.trim()) return;
  const url = URL.parse(declared, new URL(`/posts/${id}/`, siteOrigin));
  if (!url || !["http:", "https:"].includes(url.protocol)) return;
  if (url.origin !== siteOrigin) return { src: url.href, alt };
  const src = url.pathname + url.search + url.hash;
  if (url.pathname.startsWith("/posts/")) {
    try {
      const file = join(workspace, decodeURIComponent(url.pathname));
      const local = relative(workspace, file);
      if (!outside(local) && (await stat(file).catch(() => undefined))?.isFile()) {
        return { src, image: `/content/${posix(local)}`, alt };
      }
    } catch { /* Fall back to the declared URL for a malformed escape. */ }
  }
  return { src, alt };
}

function buildError(file: string, error: NodeError | null) {
  const messages = error?.shortDiagnostics.map(item => item.message).join("\n");
  return new Error(`${file}: ${messages || "Typst did not produce a document"}`);
}

export function typstCollection(kind: "posts" | "pages", titles: Record<string, string> = {}): Loader {
  const isPost = kind === "posts";
  return {
    name: `blog-typst-${kind}`,
    async load({ config, store, parseData, generateDigest, watcher, logger }) {
      const project = fileURLToPath(config.root);
      const workspace = join(project, "content");
      const directory = join(workspace, kind);
      const cache = fileURLToPath(new URL("typst-assets/", config.cacheDir));
      const compiler = NodeCompiler.create({ workspace });
      await mkdir(cache, { recursive: true });

      async function sync(initial: boolean) {
        const files = (await Array.fromAsync(glob(isPost ? "**/index.typ" : "*.typ", { cwd: directory }))).sort();
        const stale = new Set(store.keys());
        for (const entry of files) {
          const id = isPost ? posix(entry).split("/").slice(0, -1).join("/") : entry.slice(0, -4);
          if (!id) continue;
          stale.delete(id);
          const file = join(directory, entry);
          const filePath = posix(relative(project, file));
          try {
            const compiled = compiler.compileHtml({ mainFilePath: file, resetRead: true });
            const doc = compiled.result;
            if (!doc) throw buildError(filePath, compiled.takeError());
            const [raw] = compiler.query(doc, { selector: "<blog-entry>", field: "value" }) as unknown[];
            const entryData = entryMetadata.parse(raw ?? {});
            if (isPost && !entryData.date) { store.delete(id); continue; }
            const html = compiler.html(doc);
            if (!html) throw buildError(filePath, null);
            const title = Object.hasOwn(titles, id) ? titles[id] : doc.title?.trim() || id.split("/").at(-1)!;
            const $ = load(html);
            const assets = await cacheTypstImages($, cache, config.base);
            const page = prepareTypstPage($, title);
            const data = await parseData({
              id, filePath: file,
              data: {
                title,
                description: entryData.description,
                category: entryData.category ?? "未分类",
                date: entryData.date ?? undefined,
                modified: entryData.modified ?? undefined,
                pin: entryData.pin,
                cover: isPost ? await coverFor(workspace, id, entryData.cover, entryData.coverAlt) : undefined,
                titleHtml: page.titleHtml,
                titleId: page.titleId,
              },
            });
            const body = isPost && watcher ? await readFile(file, "utf8") : undefined;
            const rendered = {
              html: page.html,
              metadata: { headings: page.headings.map(h => ({ depth: h.level, slug: h.id, text: h.text })), assets },
            };
            store.set({ id, filePath, data, body, rendered, digest: generateDigest({ data, body, rendered }) });
          } catch (error) {
            if (initial && !watcher) throw error;
            logger.error(error instanceof Error ? error.message : String(error));
          }
        }
        for (const id of stale) store.delete(id);
        compiler.evictCache(watcher ? 30 : 10);
      }

      await sync(true);
      if (!watcher) return;
      // The native compiler has no dependency list API. Rebuild on workspace
      // changes so includes, shared templates and media are never stale.
      let pending: ReturnType<typeof setTimeout>;
      let queue = Promise.resolve();
      watcher.add(workspace).on("all", (event, path) => {
        if (!["add", "change", "unlink"].includes(event)) return;
        const local = relative(workspace, path);
        if (!local || outside(local) || local.startsWith(`drafts${sep}`)) return;
        clearTimeout(pending);
        pending = setTimeout(() => {
          queue = queue.then(() => sync(false)).catch(error => logger.error(String(error)));
        }, 75);
      });
    },
  };
}
