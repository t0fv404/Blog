import { createHash } from "node:crypto";
import { mkdir, readFile, readdir, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { load } from "cheerio";
import { mimes } from "mrmime";

const directory = "_typst";
const assetReference = new RegExp(`\\bsrc="[^"]*/${directory}/([a-f0-9]{24}\\.[a-z0-9]+)"`, "g");
const extensions = new Map();
for (const [extension, type] of Object.entries(mimes)) {
  if (type.startsWith("image/") && /^[a-z0-9]+$/.test(extension) && !extensions.has(type)) {
    extensions.set(type, extension);
  }
}

export function createTypstImages(base) {
  const prefix = `${base.replace(/\/+$/, "")}/${directory}/`;
  const assets = new Map();

  function extract(html) {
    if (!html.includes("data:image/")) return html;
    const $ = load(html);
    for (const element of $("img[src]").toArray()) {
      const image = $(element);
      const match = /^data:(image\/[\w.+-]+);base64,([A-Za-z0-9+/]+={0,2})$/i.exec(image.attr("src") ?? "");
      if (!match) continue;
      const type = match[1].toLowerCase();
      const subtype = type.slice("image/".length).split("+", 1)[0];
      const extension = mimes[subtype] === type ? subtype : extensions.get(type);
      if (!extension) continue;
      const bytes = Buffer.from(match[2], "base64");
      const digest = createHash("sha256").update(bytes).digest("hex").slice(0, 24);
      const name = `${digest}.${extension}`;
      if (!assets.has(name)) assets.set(name, { bytes, type });
      image.attr("src", `${prefix}${name}`);
    }
    return $.html();
  }

  function serve(server) {
    server.middlewares.use((req, res, next) => {
      const path = req.url?.split("?", 1)[0];
      if (!path?.startsWith(prefix) || (req.method !== "GET" && req.method !== "HEAD")) return next();
      const asset = assets.get(path.slice(prefix.length));
      if (!asset) return next();
      res.setHeader("Content-Type", asset.type);
      res.setHeader("Content-Length", asset.bytes.byteLength);
      res.setHeader("X-Content-Type-Options", "nosniff");
      res.setHeader("Cache-Control", "public, max-age=31536000, immutable");
      res.end(req.method === "HEAD" ? undefined : asset.bytes);
    });
  }

  async function publish(dir) {
    if (!assets.size) return;
    // Vite can compile entries that Astro does not publish (such as drafts).
    // Write only the generated assets referenced by the actual output pages.
    const used = new Set();
    for (const path of await readdir(dir, { recursive: true })) {
      if (!path.endsWith(".html")) continue;
      for (const [, name] of (await readFile(join(dir, path), "utf8")).matchAll(assetReference)) {
        if (assets.has(name)) used.add(name);
      }
    }
    if (!used.size) return;
    const target = join(dir, directory);
    await mkdir(target, { recursive: true });
    await Promise.all([...used].map(name => writeFile(join(target, name), assets.get(name).bytes)));
  }

  return { extract, serve, publish };
}
