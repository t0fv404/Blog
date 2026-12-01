import { bindCopyFeedback } from "./copy-feedback";

type TableFormat = "tsv" | "markdown" | "html";

// Use markup rather than innerText so hidden cells produce the same output,
// including line breaks, when the table is folded.
function cellText(cell: HTMLTableCellElement) {
  const parts: string[] = [];
  const read = (node: Node) => {
    if (node instanceof Text) {
      parts.push(node.data.replace(/[ \t\r\n\f]+/g, " "));
      return;
    }
    if (!(node instanceof Element) || node.matches("script, style, button, [hidden], .copy-feedback, .math-copy-hint, .table-copy-actions, .code-head, .line-numbers")) return;
    if (node.matches("br, pre")) {
      parts.push(node.matches("pre") ? `\n${node.textContent ?? ""}\n` : "\n");
      return;
    }
    const block = node.matches("p, div, li, blockquote, h1, h2, h3, h4, h5, h6");
    if (block) parts.push("\n");
    node.childNodes.forEach(read);
    if (block) parts.push("\n");
  };
  cell.childNodes.forEach(read);
  return parts.join("").replace(/[ \t]*\n[ \t]*/g, "\n").replace(/\n{2,}/g, "\n").trim();
}

// TSV and Markdown cannot carry merged cells. Keep their column positions by
// writing the value in the top-left cell and blanks in the covered cells.
function tableValues(table: HTMLTableElement) {
  const rows = [...table.rows];
  const grid: string[][] = rows.map(() => []);
  for (const [y, row] of rows.entries()) {
    const section = row.parentElement;
    const rowsLeft = section instanceof HTMLTableSectionElement ? section.rows.length - row.sectionRowIndex : rows.length - y;
    let x = 0;
    for (const cell of row.cells) {
      while (grid[y][x] !== undefined) x++;
      const height = Math.min(cell.rowSpan || rowsLeft, rowsLeft);
      for (let r = y; r < y + height; r++) {
        for (let c = x; c < x + cell.colSpan; c++) grid[r][c] = "";
      }
      grid[y][x] = cellText(cell);
      x += cell.colSpan;
    }
  }
  const width = grid.reduce((max, row) => Math.max(max, row.length), 0);
  return grid.map((row) => Array.from({ length: width }, (_, x) => row[x] ?? ""));
}

function toTsv(rows: string[][]) {
  return rows.map((row) => row.map((cell) => cell.replace(/[\t\r\n]+/g, " ")).join("\t")).join("\n");
}

function toMarkdown(rows: string[][], table: HTMLTableElement) {
  if (!rows[0]?.length) return "";
  const cellText = (cell: string) => cell
    .replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    .replace(/[\\|`*_\[\]~]/g, "\\$&").replace(/\r\n?|\n/g, "<br>");
  const line = (row: string[]) => `| ${row.map(cellText).join(" | ")} |`;
  const hasHeader = table.tHead?.rows.length || [...table.rows[0].cells].every((cell) => cell.tagName === "TH");
  const header = hasHeader ? rows[0] : rows[0].map(() => "");
  const divider = header.map(() => "---");
  return [header, divider, ...(hasHeader ? rows.slice(1) : rows)].map(line).join("\n");
}

function toHtml(table: HTMLTableElement) {
  const copy = table.cloneNode(true) as HTMLTableElement;
  copy.querySelectorAll(".copy-feedback, .math-copy-hint, .table-copy-actions, .code-head, .code-copy, .line-numbers").forEach((element) => element.remove());
  // A rich-text paste may be opened on another site or in a desktop app.
  copy.querySelectorAll<HTMLAnchorElement>("a[href]").forEach((link) => { link.href = link.href; });
  copy.querySelectorAll<HTMLImageElement>("img[src]").forEach((image) => { image.src = image.src; });
  return copy.outerHTML;
}

async function copyTable(table: HTMLTableElement, format: TableFormat) {
  const clipboard = navigator.clipboard;
  if (!clipboard) throw new Error("Clipboard API unavailable");
  const values = tableValues(table);
  if (format === "markdown") {
    await clipboard.writeText(toMarkdown(values, table));
  } else if (format === "tsv") {
    await clipboard.writeText(toTsv(values));
  } else {
    if (typeof ClipboardItem === "undefined" || !clipboard.write) throw new Error("Rich clipboard unavailable");
    await clipboard.write([new ClipboardItem({
      "text/html": new Blob([toHtml(table)], { type: "text/html" }),
      "text/plain": new Blob([toTsv(values)], { type: "text/plain" }),
    })]);
  }
}

function createTableCopyActions(table: HTMLTableElement) {
  const actions = document.createElement("div");
  actions.className = "table-copy-actions";
  actions.setAttribute("role", "group");
  actions.setAttribute("aria-label", "复制表格");
  const formats = [["tsv", "TSV"], ["markdown", "Markdown"], ["html", "HTML"]] as const;
  for (const [format, label] of formats) {
    const button = document.createElement("button");
    button.type = "button";
    button.setAttribute("aria-label", `Copy ${label}`);
    const prefix = document.createElement("span");
    prefix.className = "table-copy-label-extra";
    prefix.textContent = "Copy ";
    const idle = document.createElement("span");
    idle.append(prefix, label);
    button.append(idle);
    bindCopyFeedback(button, idle, () => copyTable(table, format));
    actions.append(button);
  }
  return actions;
}

export function mountTableCopy(tables: HTMLTableElement[]) {
  for (const table of tables) {
    const scroll = table.parentElement;
    if (!table.isConnected || !table.rows.length || !scroll || scroll.closest("table")) continue;
    const actions = createTableCopyActions(table);
    const details = scroll.closest("details.content-disclosure");
    // Buttons stay on the header row, independent of the fold state.
    if (details && !details.parentElement?.matches(".table-disclosure")) {
      const wrapper = document.createElement("div");
      wrapper.className = "table-disclosure fold-with-actions";
      actions.classList.add("fold-actions");
      details.replaceWith(wrapper);
      wrapper.append(details, actions);
    } else {
      scroll.before(actions);
    }
  }
}
