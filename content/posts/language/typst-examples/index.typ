#import "/typst/site.typ": template

#show: template.with(
  title: "Typst 实例集：从文本到完整文章",
  description: "一篇可查看实际效果的排版试验场：标题、列表、链接、表格、图片、公式、脚注和可复用组件都附有可复制的 Typst 源码。",
  cover: "阅读 流程.svg",
  cover-alt: "阅读、记录、回顾三个步骤。",
  pin: true,
  date: datetime(year: 2026, month: 11, day: 29),
  category: "language/Typst",
  lang: "zh",
)

// Each snippet is both rendered and printed from the same source string.
#let example(source) = {
  eval(source.text, mode: "markup")
  raw(source.text, lang: "typ", block: true)
}

这里用一份虚构的读书记录演示本博客实际支持的排版。每一节先展示渲染效果，再列出生成该效果的 Typst 代码。示例主要使用 Typst 内置语法。

= 1. 段落与行内排版

#example(```typ
这里展示了 *粗体*、_斜体_、#underline[下划线]、#strike[删除线]、#overline[上划线]、上标 E=mc#super[2]、下标 H#sub[2]O。重要内容可以使用 #highlight[高亮标记]。

第二段通常用空行分隔。想在同一段里强制换行，可以在行尾加反斜杠：\
这是同一段中的下一行。行内代码使用反引号，例如 `reading-log.typ`。
```)

= 2. 多级标题 <heading-demo>

页面模板负责生成 HTML 的一级标题。Typst 的 `= 一级节标题` 导出为 HTML 的 `h2`，`==` 导出为 `h3`，以此类推。下面四级子标题会出现在右下角的目录中。

#example(```typ
== 读书计划
先看目录，再写下自己最关心的问题。

=== 第 1 周：通读
记录论点，不急着逐句摘录。

==== 回顾任务
用一句话概括每章想解决的问题。

===== 核对行动项
把能在本周完成的事情写进待办列表。
```)

= 3. 列表与术语

#example(```typ
- 阅读材料（第 1 层）
  + 通读正文（第 2 层）
    - 整理重点（第 3 层）
      + 核对论据（第 4 层）
        - 记下页码（第 5 层）
        - 标出关键词（第 5 层）
      + 回顾结论
  + 查阅附录
- 准备笔记材料

+ 回顾笔记（第 1 层）
  - 筛选问题（第 2 层）
    + 重读相关段落（第 3 层）
      - 对照摘录和转述（第 4 层）
        + 找出遗漏的论点（第 5 层）
        + 补充对应的例子（第 5 层）
      - 检查页码
  - 记录未解决的问题
+ 写下复习计划

/ 摘录: 保留作者的原话，最好同时记录页码。
/ 转述: 用自己的话重写观点，便于检查是否理解。
```)

= 4. 链接与页内跳转

#example(```typ
- #link("https://typst.app/docs/")[Typst 官方文档]
- #link("/category/")[回到本站分类页]
- #link(<heading-demo>)[回到本文的多级标题示例]
- #link(<quote-demo>)[查看引用块示例]
- #link(<math-demo>)[跳到公式与 MathML 复制示例]
- #link(<footnote-demo>)[跳到带图片和表格的脚注示例]
- #link(<cross-reference-demo>)[跳到交叉引用示例]
```)

= 5. 引用与分隔线 <quote-demo>

#example(```typ
#quote(block: true, attribution: [示例读书笔记])[先复述论点，再判断自己是否同意。]

#html.hr()

分隔线也可以用于区分正文和附加说明。
```)

== Theorion 的引用块和提示块

下面使用 `theorion` 的原始写法。灰色竖线表示引用；其他五种块以文字标签、图标和不同颜色的竖线区分。引用块里也可以放分段、嵌套引用、列表和行内代码。

#include "callout-examples.typ"
#raw(read("callout-examples.typ"), lang: "typ", block: true)

= 6. 表格与表头

#example(```typ
#table(
  columns: (auto, 1fr, auto),
  table.header([*日期*], [*任务*], [*耗时*]),
  [周一], [通读第 1 章], [25 分钟],
  [周三], [整理读书笔记], [40 分钟],
  [周五], [回顾尚未解决的问题], [20 分钟],
)
```)

= 7. 图片、替代文本与图注

图片 `阅读 流程.svg` 与本文放在同一目录。`#image` 可单独显示图片；包在 `#figure` 中则会生成编号和图注。

#include "image-examples.typ"
#raw(read("image-examples.typ"), lang: "typ", block: true)

列表里的封面使用同一文件，由文章开头的元数据指定：

```typ
#show: template.with(
  cover: "阅读 流程.svg",
  cover-alt: "阅读、记录、回顾三个步骤。",
  // 其余元数据（标题、描述、日期等）照常填写。
)
```

= 8. 行内与独立公式 <math-demo>

点击公式，或用 Tab 聚焦后按 Enter，可以复制 MathML。

#example(```typ
如果每天用 $t$ 分钟读书，连续读 $n$ 天，总耗时就是 $n t$ 分钟。

若每天耗时不同，可以用求和求平均：

$ t_("avg") = frac(1, n) sum_(i=1)^n t_i $

另一组公式：$E = m c^2$，以及 $sqrt(x^2 + y^2)$。
```)

= 9. 脚注与模板备注 <footnote-demo>

#include "footnote-examples.typ"
#raw(read("footnote-examples.typ"), lang: "typ", block: true)

= 10. 行内代码与带高亮的代码块

较长的示例使用四个反引号作为外层围栏，这样源码中三个反引号的 Rust 围栏也能原样显示。页面上的 Rust 代码块和下方的 Typst 源码块都可以折叠和复制。

#example(````typ
运行下面的 Rust 示例会输出一周的阅读总耗时。变量名 `minutes` 可以写成行内代码。

```rust
fn main() {
    let minutes = [25, 40, 20];
    let total: i32 = minutes.iter().sum();
    println!("Total: {total} min");
}
```
````)

= 11. 函数、数组与循环

#example(```typ
#let reading-entry(chapter, minutes) = [*#chapter*：#minutes 分钟]
#let sessions = (("第 1 章", 25), ("第 2 章", 40), ("复习", 20))

#list(..sessions.map(item => reading-entry(..item)))

#let total = sessions.map(item => item.at(1)).sum()
合计：#total 分钟。
```)

= 12. 可复用的提示块

#example(```typ
#let reminder(title, body) = block[
  *#title*：#body
]

#reminder[温馨提示][读完一章后，先独立回想一遍，不要立刻回翻原文。]
#reminder[下次开始前][用两分钟复习上一次留下的问题。]
```)

= 13. 引用文献

文献示例来自同目录的 `references.bib`。文中的引文和本节下方的参考文献由 Typst 自动生成。

#include "references.typ"
#raw(read("references.typ"), lang: "typ", block: true)

原始 BibTeX 文献条目：

#raw(read("references.bib"), lang: "bib", block: true)

= 14. 交叉引用 <cross-reference-demo>

在标题、图、表或独立公式后加上标签，例如 `<reading-flow>`，就可以在同一篇文章里用 `@reading-flow` 引用它。标签可以定义在引用之后。点击引用会跳到对应位置：标题引用显示标题文字，带图注的图表和独立公式引用显示自动编号。引用表格时，先用 `#figure` 包住 `#table`，再给这个 `#figure` 加标签。

如果想自己写链接文字，可以用 `#link(<reading-flow>)[查看流程图]`。这里的标签只在本文内有效，不是参考文献数据库中的条目。

#include "cross-reference-examples.typ"
#raw(read("cross-reference-examples.typ"), lang: "typ", block: true)
