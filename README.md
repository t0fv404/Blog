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

不需要单独安装 Typst CLI、Python、`uv` 或 Rust。Typst Node 编译器与 Pagefind 的平台二进制由 npm 安装。GitHub Actions 使用同一套命令。部署产物是纯静态文件，服务器不需要 Node.js。

## 结构

```text
content/
  posts/<slug>/index.typ     # 文章、封面和随文图片
  pages/                     # About、404 等独立页面
  typst/site.typ             # 共享模板和 Typst 元数据
src/
  content.config.ts          # Astro Content Collections 与数据校验
  lib/typst-content.ts       # 通过 Node 编译器加载 Typst 文章和页面
  lib/typst-page.ts          # 正文 HTML、目录、脚注的展示适配
  lib/typst-assets.ts        # 内容图片的缓存与资源清单
  lib/typst-asset-route.ts   # 发布内容图片，保留 /_typst/ URL
  pages/                     # 页面路由、RSS、开发搜索索引
  components/ & layouts/    # Astro 页面布局和组件
  scripts/ & styles/        # 浏览器交互和 CSS
public/                      # 网站图标、字体和公开文件
scripts/subset-font.mjs      # 可选：维护代码字体子集
site.config.mjs              # 域名、站名、导航、页脚等站点设置
```

Typst 模板输出结构化的 `metadata`。Astro 的集合加载器通过同一个 Node 编译器读取元数据和导出 HTML/MathML，不用正则读文章源码。首页、分类、文章路由、封面、RSS 和搜索从同一份集合取数据。封面走 Astro 的图片处理；正文导出的内嵌图片按内容哈希缓存并单独发布。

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

== 正文

这里开始写文章。
```

`title`、`date` 等参数也可以用 Typst 变量或表达式提供。**未完成的文章放在 `content/drafts/`**，即使正文还不能编译，也不会影响构建。发布时把文章目录移到 `content/posts/`，并设置 `date`。放在 `posts/` 中但没设置 `date` 的有效 Typst 文章也不会生成公开页面。

### 标题和层级

`title` 可以是普通字符串或 Typst 行内内容，例如：

```typ
  title: [*加粗标题* $x^2$],
  // 或者为这一篇的标题换网页字体：
  // title: html.span(style: "font-family: Georgia, serif", [标题]),
```

文章页保留排版，文章列表、浏览器标签页、搜索结果和 RSS 使用 Typst 提供的纯文本标题。普通 HTML 导出不保留 `text(font: ...)` 的字体设置；需要精确的 Typst 排版时，可以用 `title: html.frame(text(font: "Libertinus Serif")[标题])` 输出为 SVG。使用编译器未自带的字体时，构建环境仍须提供该字体。

正文 `=`、`==` 至 `======` 分别输出 `<h1>` 至 `<h6>`；第七级起用 `role="heading"` 和相应的 `aria-level`。文章名已有 `<h1>`，正文一般从 `== 第一节` 开始；开头与 `title` 同名的 `=` 标题仍只显示一次。

## 字体维护（可选）

正常构建使用仓库现有的 WOFF2，不需要重新生成。若要刷新代码字体子集，先构建网站，再将环境变量 `SARASA_TTF` 指向 Sarasa Mono SC 的原始 TTF，执行 `npm run fonts:subset`。该命令也在 Node.js 中运行。
