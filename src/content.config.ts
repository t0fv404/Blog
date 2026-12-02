import { defineCollection, type SchemaContext } from "astro:content";
import { z } from "astro/zod";
import { typstCollection } from "./lib/typst-content";

const entrySchema = ({ image }: SchemaContext) => z.object({
  title: z.string(),
  description: z.string(),
  category: z.string(),
  pin: z.boolean(),
  date: z.iso.date().optional(),
  modified: z.iso.date().optional(),
  cover: z.object({ src: z.string(), alt: z.string(), image: image().optional() }).optional(),
  titleHtml: z.string().optional(),
  titleId: z.string(),
});

export const collections = {
  posts: defineCollection({ loader: typstCollection("posts"), schema: ctx => entrySchema(ctx).extend({ date: z.iso.date() }) }),
  pages: defineCollection({
    loader: typstCollection("pages", { about: "关于", "404": "404 - 页面未找到" }),
    schema: entrySchema,
  }),
};
