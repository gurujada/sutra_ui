// The browser half of Markdown in SutraUI.Response: formulas, and the copy button of a code block.
//
// The server writes a formula as <sutra-math>x^2</sutra-math>, its source as plain text. With
// KaTeX at hand the element draws it as MathML, which browsers render by themselves (no fonts, no
// stylesheet). It draws in a shadow root, so a LiveView patch only ever meets the text the server
// wrote: an answer that is still being written does not flicker. Without KaTeX, or while a formula
// is still half written, the source shows.

let katex = null;
let fetchKatex = null;
const drawn = new Map();

/**
 * The KaTeX to draw formulas with: `useMath(katex)` in app.js, or `useMath(() => import("katex"))`
 * to fetch it when the first formula appears. A global `katex` is found too.
 */
export function useMath(engine) {
  fetchKatex = typeof engine === "function" ? engine : null;
  katex = fetchKatex ? null : engine;
  drawn.clear();
  if (typeof document === "undefined") return;
  for (const el of document.querySelectorAll("sutra-math")) el.draw?.();
}

/**
 * A formula as MathML markup; null when there is no KaTeX or it cannot read the source.
 * @param {string} source
 * @param {boolean} display on a line of its own
 * @returns {string | null}
 */
export function mathML(source, display) {
  const engine = katex ?? globalThis.katex;
  if (!source.trim()) return null;
  if (!engine?.renderToString) {
    const fetching = fetchKatex;
    fetchKatex = null;
    fetching?.().then((module) => useMath(module.default ?? module), () => {});
    return null;
  }
  const key = `${display ? "D" : "I"}${source}`;
  if (drawn.has(key)) return drawn.get(key);
  let html = null;
  try {
    html = engine.renderToString(source, { displayMode: display, output: "mathml", throwOnError: true, trust: false });
  } catch {
    // half written, or not LaTeX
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
        // LiveView takes `data-drawn` away when it patches; it is put back before the next paint.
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
    },
  );
}

if (typeof document !== "undefined") {
  // One listener for every code block, so they need no hook and no id.
  document.addEventListener("click", (e) => {
    const button = e.target.closest?.("[data-copy-code]");
    const code = button?.closest(".response-code")?.querySelector("pre");
    if (!code) return;
    navigator.clipboard?.writeText(code.textContent.replace(/\n$/, "")).then(
      () => {
        button.setAttribute("data-copied", "");
        setTimeout(() => button.removeAttribute("data-copied"), 1600);
      },
      () => {},
    );
  });
}
