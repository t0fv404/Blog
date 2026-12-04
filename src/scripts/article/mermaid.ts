const root = document.documentElement;
let mermaidPromise: Promise<typeof import("mermaid").default> | undefined;
let mermaidId = 0;
let diagramObserver: IntersectionObserver | undefined;
const nearbyDiagrams = new Set<HTMLElement>();
const diagramThemes = new WeakMap<HTMLElement, string>();

function loadMermaid() {
  return mermaidPromise ??= import("mermaid").then(({ default: mermaid }) => mermaid, (error) => {
    mermaidPromise = undefined;
    throw error;
  });
}

async function renderMermaidDiagram(container: HTMLElement) {
  const theme = root.dataset.theme === "dark" ? "dark" : "default";
  if (diagramThemes.get(container) === theme) return;
  diagramThemes.set(container, theme);
  const current = () => container.isConnected && diagramThemes.get(container) === theme;
  const staging = document.createElement("div");
  staging.className = "mermaid-measure";
  staging.setAttribute("aria-hidden", "true");
  try {
    const mermaid = await loadMermaid();
    if (!current()) return;
    mermaid.initialize({ startOnLoad: false, securityLevel: "strict", suppressErrorRendering: true, theme });
    // Measure HTML labels under the same article styles used by the final SVG.
    container.append(staging);
    const result = await mermaid.render(`mermaid-diagram-${++mermaidId}`, container.dataset.mermaidSource ?? "", staging);
    if (!current()) return;
    container.innerHTML = result.svg;
    result.bindFunctions?.(container);
    container.classList.remove("is-error");
    container.removeAttribute("role");
  } catch (error) {
    if (!current()) return;
    container.classList.add("is-error");
    container.setAttribute("role", "status");
    container.textContent = `Mermaid 渲染失败：${error instanceof Error ? error.message : String(error)}`;
  } finally {
    staging.remove();
  }
}

export function watchMermaidDiagram(container: HTMLElement) {
  if (!("IntersectionObserver" in window)) {
    nearbyDiagrams.add(container);
    void renderMermaidDiagram(container);
    return;
  }
  diagramObserver ??= new IntersectionObserver((entries) => {
    for (const { target, isIntersecting } of entries) {
      if (!(target instanceof HTMLElement) || !target.isConnected) continue;
      if (isIntersecting) {
        nearbyDiagrams.add(target);
        void renderMermaidDiagram(target);
      } else nearbyDiagrams.delete(target);
    }
  }, { rootMargin: "160px" });
  diagramObserver.observe(container);
}

function refreshMermaidDiagrams() {
  for (const diagram of nearbyDiagrams) void renderMermaidDiagram(diagram);
}

document.addEventListener("blog:theme-change", refreshMermaidDiagrams);
document.addEventListener("astro:before-swap", () => {
  diagramObserver?.disconnect();
  nearbyDiagrams.clear();
});
