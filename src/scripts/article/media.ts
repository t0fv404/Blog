import { createDisclosure } from "../disclosure";
import { qs, qsa } from "../dom";

export function mountMedia(article: HTMLElement) {
  const tables = qsa<HTMLTableElement>("table", article);
  for (const table of tables) {
    if (table.parentElement?.classList.contains("table-scroll")) continue;
    const scroll = document.createElement("div");
    scroll.className = "table-scroll";
    table.replaceWith(scroll);
    scroll.append(table);
  }

  const counters = { image: 0, table: 0, figure: 0 };
  const labels = { image: "图片", table: "表格", figure: "图" };
  const figureNumbers = new Map<string, number>();
  for (const element of qsa<HTMLElement>("figure, .table-scroll, img", article)) {
    if (element.closest(".content-disclosure, .post-entry, .footnote-endnote")) continue;
    // Theorion's callout labels embed their decorative icons as Typst images.
    if (element.matches('div[style^="border-inline-start:"] > p:first-child > span > img.typst-frame')) {
      element.setAttribute("alt", "");
      continue;
    }
    const isFigure = element.matches("figure");
    const kind = element.matches(".table-scroll") || (isFigure && qs("table", element)) ? "table"
      : element.matches("img") || (isFigure && qs("img", element)) ? "image" : "figure";
    // Keep a standalone image's paragraph (and any image link) intact.
    const paragraph = element.matches("img") ? element.closest("p") : null;
    const media = paragraph && !paragraph.textContent?.trim() && paragraph.querySelectorAll("img").length === 1 ? paragraph : element;
    if (!media.parentNode) continue;

    const number = ++counters[kind];
    if (isFigure && kind !== "figure" && element.id) figureNumbers.set(element.id, number);
    const label = document.createElement("span");
    label.className = "disclosure-label";
    label.textContent = `${labels[kind]}${number}：`;
    const { details, body } = createDisclosure(label, true);
    details.classList.add("content-disclosure");
    body.classList.add("disclosure-body");
    media.replaceWith(details);
    body.append(media);
  }

  if (tables.length) {
    void import("../table-clipboard").then(({ mountTableCopy }) => mountTableCopy(tables)).catch(error => {
      console.error("无法载入表格复制", error);
    });
  }

  // Keep Typst's automatic figure references in sync with the displayed order,
  // which also counts uncaptioned media. Leave hand-written links alone.
  for (const link of qsa<HTMLAnchorElement>('.figure-ref > a[href^="#"]', article)) {
    const number = figureNumbers.get(decodeURIComponent(link.hash.slice(1)));
    const suffix = link.lastChild;
    if (number !== undefined && suffix instanceof Text) suffix.data = suffix.data.replace(/\d+$/, String(number));
  }
}
