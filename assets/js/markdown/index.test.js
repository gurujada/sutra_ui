import assert from "node:assert/strict";
import { test } from "node:test";
import { mathML, useMath } from "./index.js";

test("without KaTeX a formula has no drawing, so its source shows", () => {
  assert.equal(mathML("x^2", false), null);
});

test("KaTeX is asked for MathML, once for each formula", () => {
  const asked = [];
  useMath({ renderToString: (tex, o) => (asked.push([tex, o.displayMode, o.output, o.trust]), `<math>${tex}</math>`) });
  assert.equal(mathML("x^2", false), "<math>x^2</math>");
  mathML("x^2", false);
  mathML("x^2", true);
  assert.deepEqual(asked, [["x^2", false, "mathml", false], ["x^2", true, "mathml", false]]);
});

test("a formula that is half written shows its source", () => {
  useMath({ renderToString: () => { throw new Error("Expected '}'"); } });
  assert.equal(mathML("\\frac{1", true), null);
  assert.equal(mathML("  ", true), null);
});

test("KaTeX is fetched once, when the first formula appears", async () => {
  let fetched = 0;
  useMath(async () => (fetched++, { default: { renderToString: () => "<math></math>" } }));
  assert.equal(mathML(" ", false), null);
  assert.equal(fetched, 0);
  mathML("x", false);
  mathML("y", false);
  await new Promise((done) => setTimeout(done));
  assert.equal(fetched, 1);
  assert.equal(mathML("x", false), "<math></math>");
});
