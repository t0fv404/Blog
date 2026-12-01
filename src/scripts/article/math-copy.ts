import { bindCopyFeedback } from "../copy-feedback";
import { copyText, qsa } from "../dom";

export function mountMathCopy(article: HTMLElement) {
  qsa("math", article).forEach((math) => {
    if (math.closest(".math-copy")) return;
    const block = math.getAttribute("display") === "block";
    const control: HTMLElement = document.createElement(block ? "div" : "span");
    control.className = `math-copy ${block ? "math-block" : "math-inline"}`;
    control.tabIndex = 0;
    control.setAttribute("aria-label", "复制 MathML");

    math.replaceWith(control);
    if (block) {
      const scroll = document.createElement("div");
      scroll.className = "math-scroll";
      scroll.append(math);
      control.append(scroll);
    } else {
      control.append(math);
    }

    const hint = document.createElement("span");
    hint.className = "math-copy-hint";
    hint.setAttribute("aria-hidden", "true");
    const label = document.createElement("span");
    label.textContent = "Copy MathML";
    hint.append(label);
    control.append(hint);
    bindCopyFeedback(control, label, () => copyText(new XMLSerializer().serializeToString(math)), hint);
    control.addEventListener("keydown", (event) => {
      if (event.key !== "Enter" && event.key !== " ") return;
      event.preventDefault();
      control.click();
    });
  });
}
