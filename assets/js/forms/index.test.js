import { test } from "node:test";
import assert from "node:assert/strict";
import { Unsaved, firstError, installForms, onAnswer } from "./index.js";

const form = (attrs = {}) => ({
  tagName: "FORM",
  hasAttribute: (name) => name in attrs,
  getAttribute: (name) => attrs[name] ?? null,
});

test("a form counts once something was typed in it, until it is saved", () => {
  const el = form({ "data-unsaved": "" });
  const unsaved = new Unsaved({ querySelectorAll: () => [el] });
  assert.equal(unsaved.blocker(), null);
  unsaved.touch({ form: el });
  assert.equal(unsaved.blocker(), el);
  unsaved.saved(el);
  assert.equal(unsaved.blocker(), null);
});

test("a form without data-unsaved never counts; an element that is not a form counts while it is there", () => {
  const plain = form();
  const cart = { tagName: "DIV", getAttribute: () => "" };
  const off = { tagName: "DIV", getAttribute: () => "false" };
  const page = [];
  const unsaved = new Unsaved({ querySelectorAll: () => page });
  unsaved.touch({ form: plain });
  assert.equal(unsaved.blocker(), null);
  page.push(off, cart);
  assert.equal(unsaved.blocker(), cart);
});

const node = (props) => ({ getClientRects: () => (props.hidden ? [] : [1]), matches: () => !!props.focusable, closest: () => props.field || null, ...props });

test("the first shown error wins, and a group leads to its first control", () => {
  const hidden = node({ hidden: true, focusable: true });
  const button = node({ focusable: true });
  const group = node({ field: { querySelectorAll: () => [hidden, button] } });
  const input = node({ focusable: true });
  assert.equal(firstError({ querySelectorAll: () => [hidden, input, group] }), input);
  assert.equal(firstError({ querySelectorAll: () => [hidden, group, input] }), button);
  assert.equal(firstError({ querySelectorAll: () => [hidden] }), null);
});

test("leaving asks through the app's dialog, goes on when told to, and a patch never asks", () => {
  const win = Object.assign(new EventTarget(), { CustomEvent, confirm: () => assert.fail("the app has a dialog"), history: { back: () => went.push("back") } });
  const went = [];
  const el = form({ "data-unsaved": "The post is not saved." });
  installForms(() => ({ navigate: (href) => went.push(href), words: { title: "Leave?", leave: "Leave", stay: "Stay" } }), { querySelectorAll: () => [el] }, win);

  const leave = (detail) => {
    const event = new CustomEvent("phx:before-navigate", { cancelable: true, detail });
    return win.dispatchEvent(event);
  };
  assert.equal(leave({ href: "/a" }), true, "nothing typed yet");

  const typed = new Event("input");
  Object.defineProperty(typed, "target", { value: { form: el } });
  win.dispatchEvent(typed);
  let asked = null;
  win.addEventListener("sutra-ui:ask", (event) => { event.preventDefault(); asked = event.detail; });

  assert.equal(leave({ href: "/a", patch: true }), true);
  assert.equal(leave({ href: "/a" }), false);
  assert.equal(asked.prompt.message, "The post is not saved.");
  assert.deepEqual(went, []);
  asked.yes();
  assert.deepEqual(went, ["/a"]);
  assert.equal(leave({ href: "/a" }), true, "on its way out it does not ask again");
});

test("the answer to a submit is heard whether or not the form was marked as sending already", () => {
  for (const marked of [true, false]) {
    const classes = new Set(marked ? ["phx-submit-loading"] : []);
    let changed;
    const win = {
      requestAnimationFrame: (f) => f(),
      MutationObserver: class {
        constructor(f) { changed = f; }
        observe() {}
        disconnect() { changed = () => assert.fail("heard twice"); }
      },
    };
    let answers = 0;
    onAnswer({ classList: { contains: (name) => classes.has(name) } }, () => answers++, win);
    if (!marked) { classes.add("phx-submit-loading"); changed(); }
    assert.equal(answers, 0);
    classes.clear();
    changed();
    assert.equal(answers, 1);
  }
});
