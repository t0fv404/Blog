import { readFile } from "node:fs/promises";
import type { APIRoute, GetStaticPaths } from "astro";
import { getCollection } from "astro:content";
import type { TypstAsset } from "@lib/typst-assets";

export const getStaticPaths = (async () => {
  const collections = await Promise.all([getCollection("posts"), getCollection("pages")]);
  const assets = new Map<string, TypstAsset>();
  for (const entry of collections.flat()) {
    const media = entry.rendered?.metadata?.assets as TypstAsset[] | undefined;
    for (const asset of media ?? []) assets.set(asset.name, asset);
  }
  return [...assets.values()].map(asset => ({ params: { asset: asset.name }, props: asset }));
}) satisfies GetStaticPaths;

export const GET: APIRoute<TypstAsset> = async ({ props: { file, type } }) =>
  new Response(await readFile(file), { headers: { "Content-Type": type, "Cache-Control": "public, max-age=31536000, immutable" } });
