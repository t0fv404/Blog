/// <reference types="astro/client" />

declare module "*.typ" {
  const html: string;
  export default html;
}

declare module "virtual:published-articles" {
  export const articles: Record<string, () => Promise<{ default: string }>>;
}

declare module "virtual:blog-covers" {
  const covers: Record<string, import("astro").ImageMetadata>;
  export default covers;
}
