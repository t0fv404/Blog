import { load } from "cheerio";
import { titleRuns, type Heading } from "./headings";

function formatEndnotes($: ReturnType<typeof load>) {
  $("section[role='doc-endnotes']").each((_, node) => {
    const section = $(node).addClass("footnotes-endnotes").attr("aria-label", "脚注");
    section.children("ol").removeAttr("style");
    section.prepend($("<h2></h2>").text("注释"));
    section.children("ol").children("li").each((_, itemNode) => {
      const item = $(itemNode).addClass("footnote-endnote");
      const backlink = item.find("[role='doc-backlink']").first();
      const link = backlink.children("a").first();
      const number = link.text().trim();
      if (!number) return;
      const paragraph = backlink.parent("p");
      link.remove().text(number.endsWith(".") ? number : `${number}.`).attr("aria-label", `返回脚注 ${number} 的引用处`);
      backlink.remove();
      if (paragraph.length && !paragraph.text().trim() && !paragraph.children().length) paragraph.remove();
      const body = $("<div class='footnote-body'></div>").append(item.contents());
      link.addClass("footnote-number");
      item.append(link, body);
    });
  });
  $("[role='doc-noteref'] > a").each((_, node) => {
    const link = $(node);
    link.addClass("footnote-ref-link").attr("aria-label", `跳转到脚注 ${link.text().trim()}`);
    link.parent().addClass("footnote-ref");
  });
}

// Keep renderer-specific work out of the HTML presentation pipeline.
export function prepareTypstPage(html: string, title: string) {
  const $ = load(html);
  formatEndnotes($);
  $(".quote-block > .quote-body > .quote-attribution").each((_, node) => {
    const credit = $(node);
    const paragraph = credit.prev("p");
    if (paragraph.length) paragraph.append(" ", credit);
  });
  $("img:not([loading])").attr("loading", "lazy");
  $("img:not([decoding])").attr("decoding", "async");
  const first = $("h1, h2").first();
  if (first.text().trim() === title.trim() && !first.attr("id")) first.remove();

  const usedIds = new Set($("[id]").map((_, element) => $(element).attr("id")!).get());
  const headings: Heading[] = [];
  $("h1, h2, h3, h4, h5, h6").each((index, node) => {
    const heading = $(node);
    let id = heading.attr("id");
    if (!id) {
      id = `heading-${index + 1}`;
      while (usedIds.has(id)) id += "-";
      usedIds.add(id);
      heading.attr("id", id);
    }
    headings.push({ id, text: heading.text().trim(), level: Math.max(2, Number(node.tagName[1])) });
    heading.add(heading.find("*").not("svg, svg *, math, math *, .heading-en, .heading-en *")).contents().each((_, child) => {
      if (child.type !== "text" || !/[A-Za-z0-9]/.test(child.data)) return;
      const runs = titleRuns(child.data);
      const parts = runs.flatMap(run => run.english
        ? $('<span class="heading-en"></span>').text(run.text).toArray()
        : $('<span></span>').text(run.text).contents().toArray());
      $(child).replaceWith(parts);
    });
  });
  const styles = $("head style").toArray().map(element => $.html(element)).join("");
  return { html: ($("body").html() ?? "") + styles, headings };
}
