import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

// Runs the runtime hook of input_otp as it ships.
const source = readFileSync(new URL("../../../lib/sutra_ui/input_otp.ex", import.meta.url), "utf8");
const hook = new Function("return (" + source.match(/name="\.InputOTP"[^>]*>([\s\S]*?)<\/script>/)[1] + ")");

function mounted(length = 6, values = "") {
  const slots = Array.from({ length }, (_, i) => ({ value: values[i] || "", focus() { otp.focused = i; }, select() {}, addEventListener() {} }));
  const hidden = { value: "", dispatchEvent() {} };
  const otp = Object.assign(hook(), {
    el: { getAttribute: () => null, dataset: { length: String(length), pattern: "[0-9]", onComplete: "done" }, querySelector: () => hidden, querySelectorAll: () => slots },
    events: [],
    pushEvent(name, payload) { this.events.push([name, payload.value]); },
  });
  otp.mounted();
  const input = (index, value, data) => { slots[index].value = value; otp.handleInput({ target: slots[index], data }, index); };
  return { otp, slots, hidden, input };
}

test("a code filled into the first slot is spread over all of them", () => {
  const { otp, slots, hidden, input } = mounted();
  input(0, "482913", null);
  assert.deepEqual(slots.map((s) => s.value), ["4", "8", "2", "9", "1", "3"]);
  assert.equal(hidden.value, "482913");
  assert.deepEqual(otp.events, [["done", "482913"]]);
});

test("a whole code starts at the first slot wherever it was put", () => {
  const { hidden, input } = mounted();
  input(3, "482 913", null);
  assert.equal(hidden.value, "482913");
});

test("a digit typed over another replaces it and moves on", () => {
  const { otp, slots, input } = mounted(6, "12");
  input(0, "71", "7");
  assert.equal(slots[0].value, "7");
  assert.equal(otp.focused, 1);
});

test("what the pattern refuses leaves the slot empty", () => {
  const { slots, input } = mounted();
  input(0, "x", "x");
  assert.equal(slots[0].value, "");
});
