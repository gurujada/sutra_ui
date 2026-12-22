import test from "node:test";
import assert from "node:assert/strict";
import { labels } from "./labels.js";

const ENGLISH = { close: "Close", days: "%{count} days" };

test("the English is the default, with values filled in", () => {
  const t = labels(ENGLISH);
  assert.equal(t("close"), "Close");
  assert.equal(t("days", { count: 0 }), "0 days");
});

test("the app's words win, key by key", () => {
  const t = labels(ENGLISH, JSON.stringify({ days: "%{count} días" }));
  assert.equal(t("days", { count: 3 }), "3 días");
  assert.equal(t("close"), "Close");
});

test("a value is inserted as it is, and an unknown mark stays", () => {
  const t = labels({ a: "%{x} %{y}" });
  assert.equal(t("a", { x: "$& %{y}" }), "$& %{y} %{y}");
});

test("broken JSON keeps the English", () => {
  assert.equal(labels(ENGLISH, "{")("close"), "Close");
});
