/* sutra_ui markdown source-hash:46e3800da2a8238c (built by mix assets.build; do not edit) */

// assets/js/markdown/index.js
var katex = null;
var fetchKatex = null;
var drawn = /* @__PURE__ */ new Map();
function useMath(engine) {
  fetchKatex = typeof engine === "function" ? engine : null;
  katex = fetchKatex ? null : engine;
  drawn.clear();
  if (typeof document === "undefined") return;
  for (const el of document.querySelectorAll("sutra-math")) el.draw?.();
}
function mathML(source, display) {
  const engine = katex ?? globalThis.katex;
  if (!source.trim()) return null;
  if (!engine?.renderToString) {
    const fetching = fetchKatex;
    fetchKatex = null;
    fetching?.().then((module) => useMath(module.default ?? module), () => {
    });
    return null;
  }
  const key = `${display ? "D" : "I"}${source}`;
  if (drawn.has(key)) return drawn.get(key);
  let html = null;
  try {
    html = engine.renderToString(source, { displayMode: display, output: "mathml", throwOnError: true, trust: false });
  } catch {
  }
  if (drawn.size > 500) drawn.clear();
  drawn.set(key, html);
  return html;
}
if (typeof customElements !== "undefined" && !customElements.get("sutra-math")) {
  customElements.define(
    "sutra-math",
    class extends HTMLElement {
      connectedCallback() {
        this.observer ??= new MutationObserver(() => this.draw());
        this.observer.observe(this, { characterData: true, childList: true, subtree: true, attributeFilter: ["data-drawn"] });
        this.draw();
      }
      disconnectedCallback() {
        this.observer?.disconnect();
      }
      draw() {
        const source = this.textContent;
        if (this.drawn === source && this.shadowRoot) {
          this.toggleAttribute("data-drawn", true);
          return;
        }
        const html = mathML(source, this.hasAttribute("data-display"));
        if (html === null) {
          if (this.shadowRoot) this.shadowRoot.innerHTML = "<slot></slot>";
          this.drawn = null;
          this.removeAttribute("data-drawn");
          return;
        }
        const root = this.shadowRoot ?? this.attachShadow({ mode: "open" });
        root.innerHTML = html;
        this.drawn = source;
        this.toggleAttribute("data-drawn", true);
      }
    }
  );
}
if (typeof document !== "undefined") {
  document.addEventListener("click", (e) => {
    const button = e.target.closest?.("[data-copy-code]");
    const code = button?.closest(".response-code")?.querySelector("pre");
    if (!code) return;
    navigator.clipboard?.writeText(code.textContent.replace(/\n$/, "")).then(
      () => {
        button.setAttribute("data-copied", "");
        setTimeout(() => button.removeAttribute("data-copied"), 1600);
      },
      () => {
      }
    );
  });
}
export {
  mathML,
  useMath
};
