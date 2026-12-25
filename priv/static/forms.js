/* sutra_ui forms source-hash:0d73c5ae253a213a (built by mix assets.build; do not edit) */

// assets/js/forms/index.js
var ERRORS = '[aria-invalid="true"], .field-error, [role="alert"]';
var FOCUSABLE = 'input:not([type="hidden"]):not([disabled]), select:not([disabled]), textarea:not([disabled]), button:not([disabled]), [tabindex]:not([tabindex="-1"])';
var shown = (el) => el.getClientRects().length > 0;
function firstError(form) {
  const error = [...form.querySelectorAll(ERRORS)].find(shown);
  if (!error) return null;
  if (error.matches(FOCUSABLE)) return error;
  const field = error.closest(".fieldset, .radio-group, .live-select") || error;
  return [...field.querySelectorAll(FOCUSABLE)].find(shown) || error;
}
function onAnswer(form, done, win) {
  let sent = form.classList.contains("phx-submit-loading");
  const observer = new win.MutationObserver(() => {
    if (form.classList.contains("phx-submit-loading")) sent = true;
    else if (sent) {
      observer.disconnect();
      win.requestAnimationFrame(done);
    }
  });
  observer.observe(form, { attributes: true, attributeFilter: ["class"] });
}
var Unsaved = class {
  constructor(doc) {
    this.doc = doc;
    this.typed = /* @__PURE__ */ new WeakSet();
  }
  touch(target) {
    const form = target?.form || target?.closest?.("form");
    if (form?.hasAttribute("data-unsaved")) this.typed.add(form);
  }
  saved(form) {
    this.typed.delete(form);
  }
  /** The element that must not be left yet: a typed form, or anything else that says so. */
  blocker() {
    return [...this.doc.querySelectorAll("[data-unsaved]")].find(
      (el) => el.getAttribute("data-unsaved") !== "false" && (el.tagName !== "FORM" || this.typed.has(el))
    ) || null;
  }
};
var installed = false;
function installForms(root, doc = document, win = window) {
  if (installed) return;
  installed = true;
  const unsaved = new Unsaved(doc);
  let passing = false;
  const touch = (event) => unsaved.touch(event.target);
  win.addEventListener("input", touch, true);
  win.addEventListener("change", touch, true);
  win.addEventListener("sutra-ui:saved", (event) => unsaved.saved(event.target), true);
  win.addEventListener("submit", ({ target: form }) => {
    if (form?.tagName !== "FORM") return;
    if (!form.hasAttribute("phx-submit")) return unsaved.saved(form);
    onAnswer(
      form,
      () => {
        const error = form.isConnected && firstError(form);
        if (!error) return unsaved.saved(form);
        error.focus({ preventScroll: true });
        error.scrollIntoView({ block: "center" });
      },
      win
    );
  }, true);
  win.addEventListener("phx:before-navigate", (event) => {
    const { patch, pop, direction, href } = event.detail;
    if (patch || passing) return;
    const blocker = unsaved.blocker();
    if (!blocker) return;
    event.preventDefault();
    const leave = () => {
      passing = true;
      if (pop) direction === "forward" ? win.history.forward() : win.history.back();
      else root().navigate(href);
    };
    const words = root().words;
    const prompt = {
      message: blocker.getAttribute("data-unsaved") || words.message,
      title: words.title,
      verb: words.leave,
      keep: words.stay,
      tone: "danger"
    };
    const ask = new win.CustomEvent("sutra-ui:ask", { cancelable: true, detail: { prompt, yes: leave } });
    if (win.dispatchEvent(ask) && win.confirm(prompt.message)) leave();
  });
  win.addEventListener("phx:page-loading-start", ({ detail }) => {
    if (detail?.kind === "redirect") passing = true;
  });
  win.addEventListener("phx:page-loading-stop", () => passing = false);
  win.addEventListener("beforeunload", (event) => {
    if (!passing && unsaved.blocker()) event.preventDefault();
  });
}
var guard = null;
var FormGuard = {
  mounted() {
    guard = this;
    installForms(() => ({
      navigate: (href) => guard.js().navigate(href),
      words: guard.el.dataset
    }));
  }
};
export {
  FormGuard,
  Unsaved,
  firstError,
  installForms,
  onAnswer
};
