import { bindCopyFeedback } from "../copy-feedback";
import { createDisclosure } from "../disclosure";
import { copyText, qsa } from "../dom";

export function mountCodeBlocks(article: HTMLElement) {
  qsa<HTMLElement>("pre", article).forEach((pre) => {
    if (pre.closest(".code-frame")) return;
    const code = pre.querySelector("code");
    const rawText = code?.textContent ?? pre.textContent ?? "";
    const lineCount = rawText.replace(/\r?\n$/, "").split(/\r?\n/).length;
    const lang = code?.dataset.lang || "";
    const isMermaid = lang.toLowerCase() === "mermaid";

    const frame = document.createElement("div");
    frame.className = isMermaid ? "mermaid-source fold-with-actions" : "code-frame fold-with-actions";
    const language = document.createElement("span");
    language.className = "code-language";
    language.textContent = isMermaid ? "Mermaid · 源码" : lang;
    const { details, summary, body } = createDisclosure(language, !isMermaid);
    summary.className = "code-head";
    summary.setAttribute("aria-label", isMermaid ? "Mermaid 源码" : lang ? `${lang} 代码` : "代码内容");
    const copyButton = document.createElement("button");
    copyButton.className = "code-copy fold-actions";
    copyButton.type = "button";
    copyButton.setAttribute("aria-label", "复制代码");
    const copyLabel = document.createElement("span");
    copyLabel.textContent = "Copy";
    copyButton.append(copyLabel);
    bindCopyFeedback(copyButton, copyLabel, () => copyText(rawText));
    frame.append(details, copyButton);

    const scroll = document.createElement("div");
    scroll.className = "code-scroll";
    scroll.tabIndex = 0;
    scroll.setAttribute("aria-label", "代码内容");
    const gutter = document.createElement("span");
    gutter.className = "line-numbers";
    gutter.setAttribute("aria-hidden", "true");
    const lineNumbers = Array.from({ length: lineCount }, (_, index) => {
      const number = document.createElement("span");
      number.className = "line-number";
      number.textContent = String(index + 1);
      return number;
    });
    gutter.append(...lineNumbers);
    scroll.append(gutter);
    body.append(scroll);

    let activeLine: HTMLElement | undefined;
    const highlightLine = (line?: HTMLElement) => {
      if (activeLine === line) return;
      activeLine?.classList.remove("is-active");
      activeLine = line;
      if (line) {
        const top = line.getBoundingClientRect().top - scroll.getBoundingClientRect().top;
        line.classList.add("is-active");
        scroll.style.setProperty("--code-hover-line-top", `${top}px`);
      } else {
        scroll.style.removeProperty("--code-hover-line-top");
      }
    };
    // The gutter and pre use the same line height. Track the row by y position
    // so highlighting doesn't need to split or rebuild the syntax spans.
    scroll.addEventListener("pointermove", (event) => {
      if (event.pointerType === "touch") return;
      const { top, height } = lineNumbers[0].getBoundingClientRect();
      highlightLine(lineNumbers[Math.floor((event.clientY - top) / height)]);
    });
    scroll.addEventListener("pointerleave", () => highlightLine());
    scroll.addEventListener("pointercancel", () => highlightLine());
    if (isMermaid) {
      const container = document.createElement("div");
      container.className = "code-frame mermaid-frame";
      const diagram = document.createElement("div");
      diagram.className = "mermaid-diagram";
      diagram.dataset.mermaidSource = rawText;
      diagram.textContent = "正在渲染 Mermaid 图表…";
      container.append(diagram, frame);
      pre.replaceWith(container);
      void import("./mermaid").then(({ watchMermaidDiagram }) => {
        if (diagram.isConnected) watchMermaidDiagram(diagram);
      }).catch(error => console.error("无法载入 Mermaid", error));
    } else {
      pre.replaceWith(frame);
    }
    pre.classList.add("code-pre");
    scroll.append(pre);
  });
}
