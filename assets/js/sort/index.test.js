import assert from "node:assert/strict";
import { test } from "node:test";
import { follow, keyTo, layoutOf, merge } from "./index.js";

const box = (left, top, width = 100, height = 40) => ({ left, top, right: left + width, bottom: top + height });
const column = [box(0, 0), box(0, 50, 100, 80), box(0, 140)];
const row = [box(0, 0), box(110, 0, 60, 90), box(180, 0)];
const rtl = [box(220, 0), box(110, 0), box(0, 0)];
const grid = [0, 1, 2, 3, 4, 5, 6].map((i) => box((i % 3) * 110, Math.floor(i / 3) * 50));

test("the layout is read from where the items are", () => {
  assert.equal(layoutOf(column), "column");
  assert.equal(layoutOf(row), "row");
  assert.equal(layoutOf(rtl), "row");
  assert.equal(layoutOf(grid), "grid");
  assert.equal(layoutOf([box(0, 0)]), "column");
});

test("in a column the others make room for the size of the one in the hand", () => {
  const { to, offsets } = follow(column, 0, 500, 60);
  assert.equal(to, 1);
  assert.deepEqual(offsets, [{ x: 0, y: 60 }, { x: 0, y: -50 }, { x: 0, y: 0 }]);
  assert.equal(follow(column, 0, 0, 40).to, 0);
  // no further than the ends
  assert.deepEqual(follow(column, 2, 0, 999), { to: 2, offsets: [{ x: 0, y: 0 }, { x: 0, y: 0 }, { x: 0, y: 0 }] });
  assert.equal(follow(column, 2, 0, -999).to, 0);
});

test("in a row it goes sideways only", () => {
  const { to, offsets } = follow(row, 2, -100, 300);
  assert.equal(to, 1);
  assert.deepEqual(offsets, [{ x: 0, y: 0 }, { x: 110, y: 0 }, { x: -100, y: 0 }]);
});

test("from right to left, the first is on the right", () => {
  const { to, offsets } = follow(rtl, 0, -130, 0);
  assert.equal(to, 1);
  assert.deepEqual(offsets, [{ x: -130, y: 0 }, { x: 110, y: 0 }, { x: 0, y: 0 }]);
});

test("over several lines the others take each other's places", () => {
  const { to, offsets } = follow(grid, 1, 0, 50);
  assert.equal(to, 4);
  assert.deepEqual(offsets[2], { x: -110, y: 0 });
  assert.deepEqual(offsets[3], { x: 220, y: -50 });
  assert.deepEqual(offsets[5], { x: 0, y: 0 });
  assert.equal(follow(grid, 5, -220, -50).to, 0);
});

test("keys go one place along, and a line up or down", () => {
  assert.equal(keyTo(column, 0, "ArrowDown"), 1);
  assert.equal(keyTo(column, 0, "ArrowUp"), 0);
  assert.equal(keyTo(column, 0, "ArrowRight"), undefined);
  assert.equal(keyTo(row, 0, "ArrowRight"), 1);
  assert.equal(keyTo(row, 0, "ArrowDown"), undefined);
  assert.equal(keyTo(rtl, 0, "ArrowLeft"), 1);
  assert.equal(keyTo(grid, 1, "ArrowDown"), 4);
  assert.equal(keyTo(grid, 5, "ArrowDown"), 6);
  assert.equal(keyTo(grid, 6, "ArrowUp"), 3);
  assert.equal(keyTo(grid, 1, "ArrowUp"), 1);
  assert.equal(keyTo(grid, 2, "End"), 6);
  assert.equal(keyTo(grid, 2, "a"), undefined);
});

test("a chosen order holds over an older list, with what came and went meanwhile", () => {
  assert.deepEqual(merge(["a", "b", "c"], ["c", "a", "b"]), ["c", "a", "b"]);
  assert.deepEqual(merge(["a", "new", "b", "c"], ["c", "a", "b"]), ["c", "new", "a", "b"]);
  assert.deepEqual(merge(["a", "c"], ["c", "a", "b"]), ["c", "a"]);
});
