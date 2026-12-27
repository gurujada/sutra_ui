// Puts the items of a list in order: with the pointer on a handle, or the arrow keys. Used by
// SutraUI.RowsFor and SutraUI.Sortable.
//
// The items may lie in a column, in a row or on several lines: that is read from where they are,
// so the layout is the page's own CSS. While an item is in the hand only transforms change. The
// page itself changes once, when it is let go.

/** @typedef {{left: number, top: number, right: number, bottom: number}} Box */

const rightToLeft = (boxes) => boxes.length > 1 && boxes[1].left < boxes[0].left;

/**
 * "column", "row", or "grid" for a row that goes on over several lines.
 * @param {Box[]} boxes the items, in order
 */
export function layoutOf(boxes) {
  const below = boxes.slice(1).map((box, i) => box.top >= boxes[i].bottom - 1);
  if (below.every(Boolean)) return "column";
  return below.some(Boolean) ? "grid" : "row";
}

/**
 * An item dragged by `dx`, `dy`: the place it would take, and how far every item stands from its
 * own place meanwhile.
 * @param {Box[]} boxes where the items are without the drag
 * @param {number} from the one in the hand
 * @returns {{to: number, offsets: {x: number, y: number}[]}}
 */
export function follow(boxes, from, dx, dy) {
  const layout = layoutOf(boxes);
  return layout === "grid" ? followGrid(boxes, from, dx, dy) : followLine(boxes, from, dx, dy, layout);
}

const clamp = (value, low, high) => Math.max(low, Math.min(high, value));

// Items of any size: the others move by the room the one in the hand takes.
function followLine(boxes, from, dx, dy, layout) {
  const column = layout === "column";
  const sign = !column && rightToLeft(boxes) ? -1 : 1;
  const spans = boxes.map((b) => (column ? [b.top, b.bottom] : sign < 0 ? [-b.right, -b.left] : [b.left, b.right]));
  const own = spans[from];
  const by = clamp(column ? dy : dx * sign, spans[0][0] - own[0], spans.at(-1)[1] - own[1]);
  const room = own[1] - own[0] + (spans.length > 1 ? spans[1][0] - spans[0][1] : 0);

  let to = from;
  spans.forEach(([start, end], i) => {
    const middle = (start + end) / 2;
    if (i > from && own[1] + by > middle) to = i;
    if (i < from && own[0] + by < middle) to = Math.min(to, i);
  });

  const offsets = spans.map((_span, i) => {
    let along = 0;
    if (i === from) along = by;
    else if (i > from && i <= to) along = -room;
    else if (i < from && i >= to) along = room;
    return column ? { x: 0, y: along } : { x: along * sign || 0, y: 0 };
  });
  return { to, offsets };
}

// Items of about one size: the others take each other's places.
function followGrid(boxes, from, dx, dy) {
  const own = boxes[from];
  const edge = (side, pick) => pick(...boxes.map((b) => b[side]));
  const x = clamp(dx, edge("left", Math.min) - own.left, edge("right", Math.max) - own.right);
  const y = clamp(dy, edge("top", Math.min) - own.top, edge("bottom", Math.max) - own.bottom);
  const [cx, cy] = [(own.left + own.right) / 2 + x, (own.top + own.bottom) / 2 + y];
  const distance = (b) => Math.hypot((b.left + b.right) / 2 - cx, (b.top + b.bottom) / 2 - cy);
  const to = boxes.reduce((best, b, i) => (distance(b) < distance(boxes[best]) ? i : best), from);

  const offsets = boxes.map((b, i) => {
    if (i === from) return { x, y };
    const place = i > from && i <= to ? boxes[i - 1] : i < from && i >= to ? boxes[i + 1] : b;
    return { x: place.left - b.left, y: place.top - b.top };
  });
  return { to, offsets };
}

/**
 * Where a key takes an item: one place along, or a whole line in a grid.
 * @returns {number | undefined} nothing for a key that means nothing here
 */
export function keyTo(boxes, from, key) {
  const layout = layoutOf(boxes);
  const last = boxes.length - 1;
  if (key === "Home") return 0;
  if (key === "End") return last;
  if (layout === "column") return { ArrowUp: Math.max(0, from - 1), ArrowDown: Math.min(last, from + 1) }[key];

  const back = rightToLeft(boxes) ? "ArrowRight" : "ArrowLeft";
  if (key === "ArrowLeft" || key === "ArrowRight") return clamp(from + (key === back ? -1 : 1), 0, last);
  if (layout !== "grid" || (key !== "ArrowUp" && key !== "ArrowDown")) return undefined;

  const own = boxes[from];
  const middle = (b) => (b.left + b.right) / 2;
  const there = boxes.map((b, i) => ({ b, i })).filter(({ b }) => (key === "ArrowUp" ? b.bottom <= own.top + 1 : b.top >= own.bottom - 1));
  if (!there.length) return from;
  const lineAt = key === "ArrowUp" ? Math.max(...there.map(({ b }) => b.top)) : Math.min(...there.map(({ b }) => b.top));
  const line = there.filter(({ b }) => Math.abs(b.top - lineAt) < own.bottom - own.top);
  return line.reduce((best, one) => (Math.abs(middle(one.b) - middle(own)) < Math.abs(middle(best.b) - middle(own)) ? one : best)).i;
}

/**
 * The order to show when `wanted` was chosen here and the page now holds `present`: what is known
 * takes the chosen order, what is new stays where the server put it, what is gone is gone.
 * @param {string[]} present
 * @param {string[]} wanted
 */
export function merge(present, wanted) {
  const known = wanted.filter((id) => present.includes(id));
  return present.map((id) => (wanted.includes(id) ? known.shift() : id));
}

let said = null;

/** Tells a screen reader, from one place for the whole page. */
function say(text) {
  if (!said?.isConnected) {
    said = document.createElement("div");
    said.className = "sr-only";
    said.setAttribute("role", "status");
    document.body.append(said);
  }
  // The same words twice are news only when they were gone in between.
  said.textContent = "";
  setTimeout(() => { said.textContent = text; }, 50);
}

// Events a list has taken for itself, so that one around it leaves them alone.
const taken = new WeakSet();

const calm = () => window.matchMedia("(prefers-reduced-motion: reduce)").matches;

export class Sorter {
  /**
   * @param {object} options
   * @param {HTMLElement} options.root hears the pointer and the keys. A `[data-handle]` in each
   *   item takes hold of it; `data-said` on the root is what is said after a move
   * @param {() => HTMLElement[]} options.items the items, in order
   * @param {(item: HTMLElement, how: "pointer" | "key") => void} options.moved after a move
   */
  constructor({ root, items, moved }) {
    Object.assign(this, { root, items, moved });
    this.drag = null;
    this.gliding = [];
    root.addEventListener("pointerdown", (e) => this.grab(e));
    root.addEventListener("keydown", (e) => this.key(e));
  }

  /** The item and its handle, unless the handle belongs to a list inside an item. */
  held(e) {
    const handle = !taken.has(e) && e.target.closest?.("[data-handle]");
    const item = handle && this.items().find((one) => one.contains(handle));
    if (!item) return null;
    taken.add(e);
    return { item, handle };
  }

  key(e) {
    const held = this.held(e);
    if (!held || this.drag || e.ctrlKey || e.metaKey || e.altKey) return;
    const items = this.items();
    const from = items.indexOf(held.item);
    const seen = this.measure(items);
    this.still();
    const to = keyTo(this.measure(items), from, e.key);
    if (to === undefined) return;
    e.preventDefault();
    if (to === from) return;
    this.place(items, from, to, seen, held.item);
    held.handle.focus({ preventScroll: true });
    this.done(held.item, "key");
  }

  done(item, how) {
    this.tell(item);
    this.moved(item, how);
  }

  /** Says where an item is now. */
  tell(item) {
    const items = this.items();
    const words = this.root.dataset.said;
    if (words) say(words.replace("%{index}", items.indexOf(item) + 1).replace("%{count}", items.length));
  }

  measure(items) {
    return items.map((el) => el.getBoundingClientRect());
  }

  /** Ends the gliding: an item is measured where it is, not on its way there. */
  still() {
    for (const animation of this.gliding) animation.cancel();
    this.gliding = [];
  }

  grab(e) {
    const held = this.held(e);
    if (!held || e.button !== 0 || this.drag) return;
    e.preventDefault();
    const { item, handle } = held;
    handle.focus({ preventScroll: true });

    const items = this.items();
    const list = item.parentElement;
    this.still();
    const boxes = this.measure(items);
    const from = items.indexOf(item);
    const sideways = layoutOf(boxes) === "row";
    const scroller = this.scroller(list, sideways);
    const at = () => {
      const box = list.getBoundingClientRect();
      return { x: list.scrollLeft - box.left, y: list.scrollTop - box.top };
    };
    const origin = at();
    const pointer = { x: e.clientX, y: e.clientY };
    let to = from;
    let frame = null;

    const draw = () => {
      const now = at();
      const next = follow(boxes, from, pointer.x - e.clientX + now.x - origin.x, pointer.y - e.clientY + now.y - origin.y);
      to = next.to;
      items.forEach((el, i) => {
        const { x, y } = next.offsets[i];
        el.style.transform = x || y ? `translate(${x}px, ${y}px)` : "";
      });
    };

    const mark = (on) => {
      item.toggleAttribute("data-dragging", on);
      list.toggleAttribute("data-sorting", on);
    };

    // Near the edge of what is on screen, the list scrolls along.
    const scroll = () => {
      const by = this.edge(scroller, sideways, pointer);
      if (by) {
        (scroller || window).scrollBy({ [sideways ? "left" : "top"]: by, behavior: "instant" });
        draw();
      }
      frame = requestAnimationFrame(scroll);
    };

    const move = (ev) => {
      pointer.x = ev.clientX;
      pointer.y = ev.clientY;
      draw();
    };

    const end = (keep) => {
      cancelAnimationFrame(frame);
      handle.removeEventListener("pointermove", move);
      handle.removeEventListener("pointerup", drop);
      handle.removeEventListener("pointercancel", cancel);
      window.removeEventListener("keydown", escape, true);
      this.drag = null;
      mark(false);
      const there = keep ? to : from;
      this.place(items, from, there, null, keep ? item : null);
      // An element that moves in the page loses the focus.
      handle.focus({ preventScroll: true });
      if (there !== from) this.done(item, "pointer");
    };
    const drop = () => end(true);
    const cancel = () => end(false);
    const escape = (ev) => {
      if (ev.key !== "Escape") return;
      ev.preventDefault();
      ev.stopPropagation();
      cancel();
    };

    this.drag = { items, cancel, redraw: () => { mark(true); draw(); } };
    mark(true);
    handle.setPointerCapture(e.pointerId);
    handle.addEventListener("pointermove", move);
    handle.addEventListener("pointerup", drop);
    handle.addEventListener("pointercancel", cancel);
    window.addEventListener("keydown", escape, true);
    frame = requestAnimationFrame(scroll);
  }

  /** Puts back what is in the hand. */
  cancel() {
    this.drag?.cancel();
  }

  /** After a patch: what is in the hand stays there, unless the list is another one now. */
  refresh() {
    if (!this.drag) return;
    const now = this.items();
    const { items } = this.drag;
    if (now.length === items.length && now.every((el, i) => el === items[i])) this.drag.redraw();
    else this.drag.cancel();
  }

  /** Puts one item in another place; every item glides there from where it was seen. */
  place(items, from, to, seen, show) {
    this.glide(items, seen, () => {
      items.forEach((el) => { el.style.transform = ""; });
      // Not when it is gone from the page meanwhile.
      if (from !== to && items[from].isConnected && items[to].isConnected) items[to][to > from ? "after" : "before"](items[from]);
      // Before it glides: on its way it still seems to be where it was.
      show?.scrollIntoView({ block: "nearest", inline: "nearest", behavior: "instant" });
    });
  }

  /** Puts all items in this order. */
  arrange(wanted, { glide = true } = {}) {
    const items = this.items();
    if (wanted.every((el, i) => el === items[i])) return;
    const focused = document.activeElement;
    const change = () => {
      const start = document.createComment("");
      items[0].before(start);
      let last = start;
      for (const el of wanted) {
        if (last.nextElementSibling !== el) last.after(el);
        last = el;
      }
      start.remove();
    };
    if (glide) this.glide(items, null, change);
    else change();
    if (this.root.contains(focused) && document.activeElement !== focused) focused.focus({ preventScroll: true });
  }

  // From where the items were seen, on their way or not, to where they are after the change.
  glide(items, seen, change) {
    const before = seen ?? this.measure(items);
    this.still();
    change();
    if (calm()) return;
    items.forEach((el, i) => {
      const now = el.getBoundingClientRect();
      const x = before[i].left - now.left;
      const y = before[i].top - now.top;
      if (Math.abs(x) < 1 && Math.abs(y) < 1) return;
      this.gliding.push(el.animate([{ transform: `translate(${x}px, ${y}px)` }, { transform: "none" }], { duration: 180, easing: "cubic-bezier(0.2, 0, 0, 1)" }));
    });
  }

  /** What scrolls the list, itself or around it; null for the page. */
  scroller(list, sideways) {
    for (let el = list; el && el !== document.body; el = el.parentElement) {
      const style = getComputedStyle(el);
      const more = sideways ? el.scrollWidth > el.clientWidth : el.scrollHeight > el.clientHeight;
      if (more && /auto|scroll/.test(sideways ? style.overflowX : style.overflowY)) return el;
    }
    return null;
  }

  edge(scroller, sideways, pointer) {
    if (sideways && !scroller) return 0;
    const box = scroller?.getBoundingClientRect() ?? { top: 0, bottom: window.innerHeight };
    const [start, end, at] = sideways ? [box.left, box.right, pointer.x] : [box.top, box.bottom, pointer.y];
    const zone = Math.min(56, (end - start) / 4);
    return at < start + zone ? -8 : at > end - zone ? 8 : 0;
  }
}
