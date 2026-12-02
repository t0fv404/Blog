#let template-refs(content) = {
  show ref: it => {
    let el = it.element
    if el != none and el.func() == math.equation {
      return link(el.location(), numbering(el.numbering, ..counter(math.equation).at(el.location())))
    }
    if el != none and el.func() == heading {
      return link(el.location(), smartquote() + it.element.body + smartquote())
    }
    if target() == "html" and el != none and el.func() == figure and it.supplement == auto and it.form == "normal" {
      return html.span(class: "figure-ref", it)
    }
    it
  }
  content
}

#let template-figures(content) = {
  // The HTML disclosure provides the label; the caption keeps only its body.
  show figure.caption: it => if target() == "html" {
    html.elem("figcaption", it.body)
  } else {
    it
  }

  content
}

// A deliberately small Typst layer. Astro owns the page shell, navigation,
// metadata and routing; Typst only renders the article body.
#let template-quotes(content) = {
  show quote.where(block: true): it => if target() == "html" {
    html.elem("blockquote", attrs: (class: "quote-block"), {
      html.div(class: "quote-body", {
        it.body
        if it.attribution != none {
          html.span(class: "quote-attribution", [— #it.attribution])
        }
      })
    })
  } else {
    it
  }
  content
}

#let template(
  title: "", // 标题：字符串或 Typst 行内内容
  author: "t0fv404", // 作者
  description: "", // 文章概览
  cover: none, // 封面图片
  cover-alt: "", // 图片描述
  pin: false, // 是否置顶
  lang: "zh", // 文章语言
  date: none, // 发布日期
  modified: none, // 修改日期
  category: none, // 文章类型
  content,
) = {
  set document(title: title, author: author)
  set text(lang: lang)
  // Leave equation rendering to Typst’s native HTML/MathML exporter.
  set math.equation(numbering: "(1)")
  show: template-refs
  show: template-figures
  show: template-quotes
  // Keep Typst's numbering and links; Astro uses the original level to set the HTML tag.
  show heading: it => if target() == "html" {
    html.elem("div", attrs: (data-typst-heading: str(it.level)), it)
  } else {
    it
  }
  let iso(value) = if value != none { value.display("[year]-[month]-[day]") }
  [#metadata((
    description: description,
    cover: cover,
    coverAlt: cover-alt,
    pin: pin,
    date: iso(date),
    modified: iso(modified),
    category: category,
  )) <blog-entry>]
  // A string title uses the site's regular styling; only rich titles need a fragment.
  if type(title) != str {
    context if target() == "html" {
      html.elem("div", attrs: (data-typst-title: ""), title)
    }
  }
  content
}
