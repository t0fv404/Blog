import { getPostSource, posts } from "../lib/posts";

export function GET() {
  return Response.json(posts.map(({ slug, title, description, category, date, url }) => ({
    title, description, category, date, url,
    // Full-text search is served by Pagefind in production. Raw text is only
    // needed by the dev fallback, before the Pagefind index exists.
    ...(import.meta.env.DEV ? { content: getPostSource(slug) } : {}),
  })));
}
