import type { Heading } from "./headings";
import type { PostMeta } from "./posts";

export interface PostGroup {
  posts: PostMeta[];
  sections: (PostGroup & { heading: Heading })[];
}

export function groupPosts(posts: PostMeta[], by: "date" | "category") {
  let index = 1;
  const headings: Heading[] = [];
  const entries = posts.map(post => ({
    post,
    path: by === "date"
      ? [post.date.slice(0, 4), `${Number(post.date.slice(5, 7))}月`]
      : post.category.split("/").map(part => part.trim()).filter(Boolean),
  }));
  if (by === "date" && posts.some(post => post.pin)) headings.push({ id: `heading-${index++}`, text: "置顶", level: 2 });

  function group(items: typeof entries, depth = 0): PostGroup {
    const posts: PostMeta[] = [];
    const buckets = new Map<string, typeof entries>();
    for (const entry of items) {
      const key = (entry.path.length ? entry.path : ["未分类"])[depth];
      if (!key) posts.push(entry.post);
      else {
        if (!buckets.has(key)) buckets.set(key, []);
        buckets.get(key)!.push(entry);
      }
    }
    const sorted = [...buckets];
    if (by === "category") sorted.sort(([a], [b]) => a.localeCompare(b));
    return { posts, sections: sorted.map(([text, children]) => {
      const heading = { id: `heading-${index++}`, text, level: Math.min(6, depth + 2) };
      headings.push(heading);
      return { heading, ...group(children, depth + 1) };
    }) };
  }

  const pinned = by === "date" ? posts.filter(post => post.pin) : [];
  const tree = group(by === "date" ? entries.filter(({ post }) => !post.pin) : entries);
  return { tree, headings, pinned };
}
