import { isValidDate, readMetadata } from "./frontmatter.mjs";

export type PostMeta = {
  slug: string;
  url: string;
  title: string;
  description: string;
  date: string;
  modified?: string;
  category: string;
  cover?: { src: string; alt: string };
  pin: boolean;
};

const rawPosts = import.meta.glob<string>("/content/posts/**/index.typ", {
  eager: true,
  query: "?raw",
  import: "default",
});

const sourcePath = (slug: string) => `/content/posts/${slug}/index.typ`;
export const getPostSource = (slug: string) => rawPosts[sourcePath(slug)] ?? "";

function coverFor(path: string | undefined, alt: string, postUrl: string) {
  if (!path?.trim()) return;
  try {
    const base = new URL(postUrl, "https://blog.invalid");
    const url = new URL(path, base);
    if (!/^https?:$/.test(url.protocol)) return;
    return { src: url.origin === base.origin ? `${url.pathname}${url.search}${url.hash}` : url.href, alt };
  } catch { return; }
}

export const posts: PostMeta[] = Object.entries(rawPosts).flatMap(([path, raw]) => {
  const fields = readMetadata(raw);
  const date = fields.get("date");
  if (!isValidDate(date)) return [];
  const slug = path.slice("/content/posts/".length, -"/index.typ".length);
  const url = `/posts/${slug}/`;
  return [{
    slug, url, date,
    title: fields.get("title") ?? slug.split("/").at(-1) ?? "Untitled",
    description: fields.get("description") ?? "",
    modified: fields.get("modified"),
    category: fields.get("category") ?? "未分类",
    pin: fields.get("pin") === "true",
    cover: coverFor(fields.get("cover"), fields.get("cover-alt") ?? "", url),
  }];
}).sort((a, b) => b.date.localeCompare(a.date));
