# t0fv's blog

一个用 Typst 写文章、用 Astro 生成静态网页的个人博客。

## 结构

项目树：
```text
blogs-astro/
├── .github/
│   ├── dependabot.yml                 # 自动检查 npm 和 GitHub Actions 依赖更新
│   └── workflows/
│       └── deploy-pages.yml           # 检查、构建并部署到 GitHub Pages
├── content/                           # Typst 内容根目录，也是 Typst 的编译根
│   ├── pages/
│   │   ├── about.typ                  # About 页面正文
│   │   └── 404.typ                    # 404 页面正文
│   ├── posts/                         # 文章目录；每篇文章的入口是 index.typ
│   │   ├── computer/
│   │   ├── environment/
│   │   ├── experience/
│   │   ├── language/
│   │   ├── note/
│   │   └── os/
│   └── typst/
│       └── site.typ                   # 全部文章共用的 Typst 模板和 HTML 规则
├── public/
│   ├── favicon.ico                    # 网站图标
│   └── fonts/                         # 网站使用的字体及许可证
├── src/
│   ├── components/                    # 可复用 Astro 组件
│   │   ├── SiteHeader.astro           # 顶栏、导航、主题按钮、RSS、搜索
│   │   ├── SearchBox.astro            # 搜索输入框；聚焦后按需初始化 Pagefind
│   │   ├── ReadingTools.astro         # 阅读进度、目录面板、返回顶部
│   │   ├── HeadingTree.astro          # 构建阶段生成的目录树
│   │   ├── PostList.astro             # 首页和分类页共用的文章列表
│   │   ├── PostCover.astro            # Astro 图片封面组件
│   │   ├── TypstPage.astro            # Typst HTML 到文章布局的连接层
│   │   ├── HeadingText.astro          # 标题中的英文片段处理
│   │   └── Icon.astro                 # 共用 SVG 图标
│   ├── layouts/                       # 网站布局
│   │   ├── BaseLayout.astro           # 全站 HTML 外壳、顶栏、页脚和 Astro Router
│   │   └── ArticleLayout.astro        # 文章、首页、分类页共用的内容布局
│   ├── lib/                           # 构建阶段的数据和 HTML 处理
│   │   ├── frontmatter.mjs            # 读取并校验文章元数据
│   │   ├── posts.ts                   # 生成已发布文章列表、RSS 和搜索数据
│   │   ├── post-groups.ts             # 生成首页年月组和分类树
│   │   ├── headings.ts                # 生成目录树和标题文本处理
│   │   └── typst-page.ts              # 整理 Typst HTML、脚注、标题和目录
│   ├── pages/                         # Astro 路由
│   │   ├── index.astro                # /
│   │   ├── category/index.astro       # /category/
│   │   ├── about/index.astro          # /about/
│   │   ├── posts/[...slug].astro      # /posts/<文章路径>/
│   │   ├── 404.astro                  # 404 页面
│   │   ├── rss.xml.js                 # RSS 输出
│   │   └── search-index.json.ts        # 开发环境搜索回退数据
│   ├── scripts/                       # 浏览器端交互，不负责 Typst 编译
│   │   ├── site-interactions.ts       # 公共初始化入口
│   │   ├── theme-transition.ts        # 明暗主题切换
│   │   ├── page-navigation.ts         # Astro 换页和标题飞行
│   │   ├── reading-tools.ts           # 目录和阅读进度
│   │   ├── anchor-scroll.ts            # 页内链接平滑跳转
│   │   ├── dom.ts                     # DOM 查询、路径和复制工具
│   │   ├── disclosure.ts              # 原生 details 折叠生成器
│   │   ├── search.ts                  # Pagefind 搜索
│   │   ├── rss.ts                     # RSS 地址复制
│   │   ├── table-clipboard.ts         # 表格复制
│   │   ├── copy-feedback.ts           # Copied! 动效
│   │   └── article/                   # 文章功能按需加载
│   │       ├── mount.ts               # 按正文元素加载功能
│   │       ├── code-blocks.ts         # 代码块折叠、复制、行高亮
│   │       ├── media.ts               # 图片、表格折叠和编号
│   │       ├── math-copy.ts           # MathML 复制
│   │       ├── footnote-preview.ts    # 脚注预览
│   │       └── mermaid.ts             # Mermaid 懒加载和渲染
│   ├── env.d.ts                       # .typ 等项目类型声明
│   └── styles/                        # 页面样式
│       ├── theme.css                  # 明暗主题颜色
│       ├── layout.css                 # 全局页面和正文布局
│       ├── components.css             # 顶栏、搜索、目录和组件样式
│       ├── article.css                # 正文、代码、表格、公式和脚注
│       ├── post-list.css              # 首页和分类文章列表
│       ├── disclosure.css              # 共用折叠组件
│       ├── sarasa-subsets.css          # 生成的代码字体子集声明
│       └── transitions.css             # 页面、主题和标题动画
├── scripts/                           # 构建机/开发机使用，不发送到浏览器
│   ├── typst-html.mjs                 # 调用 Typst CLI 编译 HTML/MathML
│   ├── typst-images.mjs               # 提取并发布 Typst 内嵌图片
│   ├── post-covers.mjs                # 只打包文章声明的封面
│   ├── published-articles.mjs         # 只把有有效日期的文章加入编译图
│   └── subset-font.mjs                # 可选：生成代码字体子集
├── site.config.mjs                    # 日常站点配置
├── astro.config.mjs                   # Astro 和 Typst 编译接入配置
├── package.json                       # npm 命令和依赖
├── package-lock.json                  # 锁定实际依赖版本
├── tsconfig.json                      # TypeScript 和路径别名配置
├── README.md                          # 项目说明
├── dist/                              # npm run build 生成的部署目录，不提交
├── .astro/                            # Astro 生成的缓存和类型，不提交
└── node_modules/                      # npm 依赖，不提交
```

编译关系：

```text
content/posts/<slug>/index.typ
        │
        ▼
Astro 文章路由
        │
        ▼
scripts/typst-html.mjs
        │  调用 Typst CLI 0.15+
        ▼
Typst HTML + MathML
        │
        ▼
src/lib/typst-page.ts
        │  整理脚注、标题、目录和图片属性
        ▼
Astro Layout + Components + Styles
        │
        ▼
dist/                         # 静态网页、Pagefind 索引和图片资源
```

## 运行

运行命令：
```sh
npm ci           # 按锁文件安装依赖
npm run dev      # 启动开发服务器，地址以终端输出为准
npm run check    # 检查 Astro 和 TypeScript
npm run build    # 编译 Typst、生成静态页面和 Pagefind 搜索索引
npm run preview  # 在本地预览 dist/，需先构建
```

## 配置

| 要修改的内容 | 文件或目录 |
| --- | --- |
| 域名 `url`、站名 `title`、简介 `description`、网页语言 `lang`、图标 `favicon`、导航 `navigation`、页脚 `footer` | `site.config.mjs`；`homeDescription` 和 `aboutDescription` 分别用于首页和关于页的网页描述 |
| 关于页和 404 页正文 | `content/pages/about.typ`、`content/pages/404.typ` |
| 文章、封面和随文图片 | `content/posts/<文章路径>/` |
| 正文共享的 Typst 规则，例如公式编号、图注和交叉引用 | `content/typst/site.typ` |
| 明暗颜色、网页正文排版和文章列表样式 | `src/styles/theme.css`、`src/styles/article.css`、`src/styles/post-list.css` |
| 网站图标、字体和供读者直接下载的文件 | `public/`；例如 `/favicon.ico` 对应 `public/favicon.ico` |
| Astro 构建和 Typst 编译接入 | `astro.config.mjs`；日常写作通常不用修改 |

## 编写

每篇文章用一个目录，入口文件叫 `index.typ`。例如，`content/posts/language/demo/index.typ` 对应 `/posts/language/demo/`。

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

= 正文

这里开始写文章。
```

注意，没有 `date` 的文章不会生成公开页面。

## 依赖

编译依赖：
- nodejs >= 22 LTS
- typst cli >= 0.15

运行依赖：
- 静态博客，无依赖。