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

const headingSelector = 'h1, h2, h3, h4, h5, h6, [role="heading"][aria-level]';
const titleSelector = "[data-typst-title]";

function normalizeTypstHeadings($: ReturnType<typeof load>) {
  $("[data-typst-heading]").each((_, node) => {
    const wrapper = $(node);
    const heading = wrapper.children(headingSelector).first();
    if (!heading.length) return;
    const level = Number(wrapper.attr("data-typst-heading"));
    if (level <= 6) {
      heading[0].tagName = `h${level}`;
      heading.removeAttr("role").removeAttr("aria-level");
    } else {
      // HTML stops at h6, so preserve deeper levels using ARIA.
      heading.attr({ role: "heading", "aria-level": String(level) });
    }
    const id = wrapper.attr("id");
    if (id) heading.attr("id", id);
    wrapper.replaceWith(heading);
  });
}

export function prepareTypstPage($: ReturnType<typeof load>, title: string) {
  normalizeTypstHeadings($);
  const renderedTitle = $(titleSelector).first();
  const richTitle = renderedTitle.html();
  renderedTitle.remove();
  const first = $(headingSelector).first();
  // Keep a legacy repeated title only once, preserving its inline markup and anchor.
  const repeated = first.is("h1") && first.text().trim() === title.trim();
  const titleHtml = richTitle || (repeated && first.children().length ? first.html() : undefined);
  const titleId = repeated ? first.attr("id") : undefined;
  if (repeated) first.remove();
  formatEndnotes($);
  $(".quote-block > .quote-body > .quote-attribution").each((_, node) => {
    const credit = $(node);
    const paragraph = credit.prev("p");
    if (paragraph.length) paragraph.append(" ", credit);
  });
  $("img:not([loading])").attr("loading", "lazy");
  $("img:not([decoding])").attr("decoding", "async");
  const usedIds = new Set($("[id]").map((_, element) => $(element).attr("id")!).get());
  let mainId = titleId ?? "heading-0";
  while (usedIds.has(mainId)) mainId += "-";
  usedIds.add(mainId);
  const headings: Heading[] = [];
  $(headingSelector).each((index, node) => {
    const heading = $(node);
    let id = heading.attr("id");
    if (!id) {
      id = `heading-${index + 1}`;
      while (usedIds.has(id)) id += "-";
      usedIds.add(id);
      heading.attr("id", id);
    }
    const level = Number(heading.attr("aria-level") ?? node.tagName[1]);
    headings.push({ id, text: heading.text().trim(), level });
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
  return { html: ($("body").html() ?? "") + styles, headings, titleHtml: titleHtml ?? undefined, titleId: mainId };
}
