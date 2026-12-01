// Blog settings. Astro's build and integrations are configured separately.
export const blog = {
  url: "https://blog.t0fv404.top/",
  title: "t0fv404's blog",
  description: "t0fv404's blog",
  homeDescription: "t0fv404 的博客文章列表。",
  aboutDescription: "关于 t0fv404 的博客。",
  lang: "zh",
  favicon: "/favicon.ico",
  navigation: [
    { href: "/", label: "Home" },
    { href: "/category/", label: "Category" },
    { href: "/about/", label: "About" },
  ],
  footer: {
    copyright: "© CC BY-SA 4.0 t0fv404",
    credit: { href: "https://github.com/t0fv404/t0fv404.github.io", label: "t0fv404's blog" },
  },
};
