import { getPosts, postUrl } from "../lib/posts";

export async function GET() {
  return Response.json((await getPosts()).map(({ id, body, data: { title, description, category, date } }) => ({
    title, description, category, date, url: postUrl(id),
    // Full-text search is served by Pagefind in production.
    ...(import.meta.env.DEV ? { content: body } : {}),
  })));
}
