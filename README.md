# t0fv's blog

用 Typst 写文章、用 Astro 生成静态网页的个人博客。

## 运行

安装 Node.js **22.12+**，然后运行：

```sh
npm ci           # 安装 Astro、Typst Node 编译器和 Pagefind
npm run dev      # 本地开发
npm run check    # 类型检查
npm run build    # 生成 dist/，包括搜索索引
npm run preview  # 预览构建产物
```

## 编写文章

每篇文章有一个目录，入口为 `index.typ`。例如，`content/posts/language/demo/index.typ` 对应 `/posts/language/demo/`。

```typ
#import "/typst/site.typ": template

#show: template.with(
  title: "第一篇文章",
  description: "用于文章列表和 RSS 的摘要。",
  date: datetime(year: 2026, month: 11, day: 30),
  category: "language/Typst",
  // pin: true,
  // cover: "cover.webp",
  // cover-alt: "封面描述",
  // modified: datetime(year: 2026, month: 12, day: 1),
)

这里开始写文章。
```