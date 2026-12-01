import rss from "@astrojs/rss";
import { blog } from "../../site.config.mjs";
import { posts } from "../lib/posts";

export function GET(context) {
  return rss({
    title: blog.title,
    description: blog.description,
    site: context.site,
    items: posts.map((post) => ({
      title: post.title,
      description: post.description,
      pubDate: post.date ? new Date(`${post.date}T00:00:00Z`) : undefined,
      link: post.url,
    })),
  });
}
