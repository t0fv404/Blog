import { createHash } from "node:crypto";
import { writeFile } from "node:fs/promises";
import { join } from "node:path";
import type { CheerioAPI } from "cheerio";
import { mimes } from "mrmime";

export type TypstAsset = { name: string; type: string; file: string };

const extensions = new Map<string, string>();
for (const [extension, type] of Object.entries(mimes)) {
  if (type.startsWith("image/") && /^[a-z0-9]+$/.test(extension) && !extensions.has(type)) extensions.set(type, extension);
}

// Keep large Typst images out of both page HTML and Astro's content store.
// The collection records their manifests; the asset route publishes only those in use.
export async function cacheTypstImages($: CheerioAPI, cache: string, base: string) {
  const assets = new Map<string, TypstAsset>();
  for (const element of $("img[src^='data:image/']")) {
    const image = $(element);
    const match = /^data:(image\/[\w.+-]+);base64,([A-Za-z0-9+/]+={0,2})$/i.exec(image.attr("src") ?? "");
    if (!match) continue;
    const type = match[1].toLowerCase();
    const subtype = type.slice("image/".length).split("+", 1)[0];
    const extension = mimes[subtype] === type ? subtype : extensions.get(type);
    if (!extension) continue;
    const bytes = Buffer.from(match[2], "base64");
    const name = `${createHash("sha256").update(bytes).digest("hex").slice(0, 24)}.${extension}`;
    if (!assets.has(name)) {
      const file = join(cache, name);
      await writeFile(file, bytes, { flag: "wx" }).catch((error: NodeJS.ErrnoException) => {
        if (error.code !== "EEXIST") throw error;
      });
      assets.set(name, { name, type, file });
    }
    image.attr("src", `${base.replace(/\/$/, "")}/_typst/${name}`);
  }
  return [...assets.values()];
}
