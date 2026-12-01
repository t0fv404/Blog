function loadFeature<T>(article: HTMLElement, load: Promise<T>, mount: (feature: T) => void) {
  void load.then(feature => {
    if (article.isConnected) mount(feature);
  }).catch(error => console.error("无法载入文章功能", error));
}

export function mountArticleFeatures(article: HTMLElement) {
  if (article.dataset.contentBound) return;
  article.dataset.contentBound = "true";
  if (article.querySelector("pre")) loadFeature(article, import("./code-blocks"), feature => feature.mountCodeBlocks(article));
  if (article.querySelector("math")) loadFeature(article, import("./math-copy"), feature => feature.mountMathCopy(article));
  if (article.querySelector("figure, table, img:not(.post-cover)")) {
    loadFeature(article, import("./media"), feature => feature.mountMedia(article));
  }
  if (!article.querySelector(".footnote-ref-link")) return;
  const controller = new AbortController();
  let loading = false;
  let current: HTMLAnchorElement | undefined;
  const activate = (event: Event) => {
    const target = event.target instanceof Element && event.target.closest<HTMLAnchorElement>(".footnote-ref-link");
    if (!target || (event instanceof PointerEvent && event.pointerType === "touch")) return;
    if (event.type === "focusin" && !target.matches(":focus-visible")) return;
    current = target;
    if (loading) return;
    loading = true;
    void import("./footnote-preview").then(({ mountFootnotePreviews }) => {
      controller.abort();
      if (article.isConnected) mountFootnotePreviews(article, current);
    }).catch(error => { loading = false; console.error("无法载入脚注预览", error); });
  };
  const clear = (event: Event) => {
    if (event.target instanceof Node && current?.contains(event.target)) current = undefined;
  };
  const options = { signal: controller.signal, capture: true };
  article.addEventListener("pointerenter", activate, options);
  article.addEventListener("focusin", activate, options);
  article.addEventListener("pointerleave", clear, options);
  article.addEventListener("focusout", clear, options);
  article.addEventListener("click", clear, options);
}
