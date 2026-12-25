// What `<.form_guard />` does for every form of the app:
//
// 1. A LiveView form that comes back refused goes to its first error. On a phone the Save button
//    is far below the fields, so a refusal looks like nothing happened.
// 2. A form with `data-unsaved` asks before the person leaves it with something typed. Only what
//    a person does asks (a link, Back, a reload, closing the tab); a page the server moves on
//    never does.

const ERRORS = '[aria-invalid="true"], .field-error, [role="alert"]';
const FOCUSABLE =
  'input:not([type="hidden"]):not([disabled]), select:not([disabled]), textarea:not([disabled]), button:not([disabled]), [tabindex]:not([tabindex="-1"])';

const shown = (el) => el.getClientRects().length > 0;

/** The control to go to for the first error in `form`, or null when nothing is wrong. */
export function firstError(form) {
  const error = [...form.querySelectorAll(ERRORS)].find(shown);
  if (!error) return null;
  if (error.matches(FOCUSABLE)) return error;
  // A picker or a group marks itself or shows a message: go to the first control beside it.
  const field = error.closest(".fieldset, .radio-group, .live-select") || error;
  return [...field.querySelectorAll(FOCUSABLE)].find(shown) || error;
}

/** Runs `done` once LiveView has answered the submit of `form`. */
export function onAnswer(form, done, win) {
  // LiveView may have marked the form before this runs, whoever listened first.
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

/** Which forms hold something typed and not saved. */
export class Unsaved {
  constructor(doc) {
    this.doc = doc;
    this.typed = new WeakSet();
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
    return (
      [...this.doc.querySelectorAll("[data-unsaved]")].find(
        (el) => el.getAttribute("data-unsaved") !== "false" && (el.tagName !== "FORM" || this.typed.has(el)),
      ) || null
    );
  }
}

let installed = false;

export function installForms(root, doc = document, win = window) {
  if (installed) return;
  installed = true;
  const unsaved = new Unsaved(doc);
  let passing = false; // the person said "leave", or the server moves the page

  const touch = (event) => unsaved.touch(event.target);
  win.addEventListener("input", touch, true);
  win.addEventListener("change", touch, true);
  // Saved some other way, such as a draft kept by itself: JS.dispatch("sutra-ui:saved", to: "#form")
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
      win,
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
      tone: "danger",
    };
    // The app's own dialog (`confirm_host`) when there is one, else the browser's.
    const ask = new win.CustomEvent("sutra-ui:ask", { cancelable: true, detail: { prompt, yes: leave } });
    if (win.dispatchEvent(ask) && win.confirm(prompt.message)) leave();
  });

  win.addEventListener("phx:page-loading-start", ({ detail }) => {
    if (detail?.kind === "redirect") passing = true;
  });
  win.addEventListener("phx:page-loading-stop", () => (passing = false));

  // A reload, another site, closing the tab: the browser asks in its own words.
  win.addEventListener("beforeunload", (event) => {
    if (!passing && unsaved.blocker()) event.preventDefault();
  });
}

let guard = null;

export const FormGuard = {
  mounted() {
    guard = this;
    installForms(() => ({
      navigate: (href) => guard.js().navigate(href),
      words: guard.el.dataset,
    }));
  },
};
