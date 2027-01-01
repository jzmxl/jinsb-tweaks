// A stand-in for SpringBoard's dock. It checks the tweak's arithmetic and behaviour, NOT iOS itself.
// Every message the tweak sends must exist in real iOS headers (HEADERS=<folder with SBDockView.h ...>), else it throws.
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert");
const H = process.env.HEADERS;
const CHAIN = { SBDockView: ["SBDockView","UIView"], SBDockIconListView: ["SBDockIconListView","SBIconListView","UIView"], BSUIScrollView: ["BSUIScrollView","UIScrollView","UIView"],
  SBIconListModel: ["SBIconListModel"], SBIconListGridLayoutConfiguration: ["SBIconListGridLayoutConfiguration"], SBIconListFlowLayout: ["SBIconListFlowLayout","SBIconListGridLayout"], UIView: ["UIView"] };
const NSOBJECT = new Set(["standardUserDefaults","arrayForKey:","setObject:forKey:","sharedInstance","iconManager","iconModel","rootFolder","lists","leafIconForIdentifier:","uniqueIdentifier","isEditing","respondsToSelector:","hash","alloc","initWithFrame:","isTracking","isDecelerating"]);
const sels = {};
function has(cls, sel) {
  if (NSOBJECT.has(sel)) return true;
  return CHAIN[cls].some(c => { if (!sels[c]) { sels[c] = new Set(); for (const l of fs.readFileSync(path.join(H, c + ".h"), "utf8").split("\n")) {
    const m = l.match(/^- \(/); if (!m) continue; let s = l.slice(2), d = 0, i = 0; do { if (s[i] === "(") d++; if (s[i] === ")") d--; i++; } while (d); s = s.slice(i);
    // drop argument types (nested brackets), then keep "name:" parts
    let out = "", depth = 0; for (const ch of s) { if (ch === "(") depth++; else if (ch === ")") depth--; else if (!depth) out += ch; }
    sels[c].add(out.includes(":") ? (out.match(/[A-Za-z_]\w*:/g) || []).join("") : out.replace(";", "").trim()); } }
    return sels[c].has(sel); });
}
function world({ icons, prefs, saved = null, page = [], dock = [0, 821.667, 440, 134.333], plate = [17, 0, 406, 117.333], inset = 41.667, icon = 68 }) {
  let late = 0, id = 1, timers = []; const store = { v: saved }; const logs = [], hooks = {}, sw = [], pf = [], gone = [], sent = {};
  class V { constructor(c, f) { this.c = c; this.id = id++; this.f = f; this.subs = []; this.sup = null; this.t = 0; }
    respondsToSelector_(s) { return has(this.c, s); } hash() { return this.id; } frame() { return [...this.f]; } setFrame_(f) { this.f = [...f]; } bounds() { return [0, 0, this.f[2], this.f[3]]; }
    tag() { return this.t; } setTag_(t) { this.t = t; } superview() { return this.sup && wrap(this.sup); }
    viewWithTag_(t) { const go = v => v.t === t ? v : v.subs.map(go).find(Boolean); const r = go(this); return r ? wrap(r) : null; }
    removeFromSuperview() { if (this.sup) this.sup.subs = this.sup.subs.filter(x => x !== this); this.sup = null; }
    addSubview_(v) { v = v.__raw; v.removeFromSuperview(); this.subs.push(v); v.sup = this; }
    insertSubview_aboveSubview_(v, o) { v = v.__raw; o = o.__raw; v.removeFromSuperview(); this.subs.splice(this.subs.indexOf(o) + 1, 0, v); v.sup = this; }
    setClipsToBounds_(b) {} _continuousCornerRadius() { return 30; } _setContinuousCornerRadius_(r) { this.r = r; } }
  class Scroll extends V { constructor() { super("BSUIScrollView", [0,0,0,0]); this.o = [0,0]; this.s = [0,0]; this.i = [0,0,0,0]; }
    alloc() { return wrap(this); } initWithFrame_(f) { this.f = f; return wrap(this); }
    setContentInset_(i) { this.i = i; } contentSize() { return [...this.s]; } setContentSize_(s) { this.s = s; } contentOffset() { return [...this.o]; } setContentOffset_(o) { this.o = [...o]; } setContentOffset_animated_(o) { this.o = [...o]; }
    setScrollEnabled_(b) { this.enabled = b; } isTracking() { return !!this.tracking; } isDecelerating() { return false; } setBounces_(b) { this.b = b; } setDecelerationRate_() {}
    _scrollViewDidEndDecelerating() {} _scrollViewDidEndDraggingWithDeceleration_() {} setAlwaysBounceHorizontal_() {} setShowsHorizontalScrollIndicator_() {} setShowsVerticalScrollIndicator_() {} setContentInsetAdjustmentBehavior_() {} setScrollsToTop_() {} setDirectionalLockEnabled_() {}
    range() { return [-this.i[1], this.s[0] + this.i[3] - this.f[2]]; } }
  const config = { c: "SBIconListGridLayoutConfiguration", id: 900, n: 4, hash() { return 900; }, numberOfPortraitColumns() { return this.n; }, setNumberOfPortraitColumns_(n) { this.n = n; }, portraitLayoutInsets() { return [0, inset, 0, inset]; } };
  const layout = { c: "SBIconListFlowLayout", layoutConfiguration() { return wrap(config); } };
  const model = { c: "SBIconListModel", g: [4, 1], gridSize() { return [...this.g]; }, setGridSize_(g) { this.g = [...g]; }, numberOfIcons() { return this.k; }, get k() { return this.ic.length; }, ic: Array.from({ length: icons }, (_, i) => mk('a' + i)), icons() { return this.ic.map(wrap); }, addIcon_(i) { this.ic.push(i.__raw); } };
  function mk(n) { return { c: "SBIconListModel", n, uniqueIdentifier() { return n; } }; }
  const home = { c: "SBIconListModel", ic: page.map(mk), directlyContainsIcon_(i) { return this.ic.includes(i.__raw); }, removeIcon_(i) { this.ic = this.ic.filter(x => x !== i.__raw); } };
  const box = { c: "SBIconListModel", standardUserDefaults() { return wrap(box); }, arrayForKey_() { return store.v; }, setObject_forKey_(v) { store.v = v; }, sharedInstance() { return wrap(box); }, iconManager() { return wrap(box); }, iconModel() { return wrap(box); }, rootFolder() { return wrap(box); }, lists() { return [wrap(home)]; }, leafIconForIdentifier_(n) { return wrap([...home.ic, ...model.ic].find(i => i.n === n)); } };
  const stockFrame = [-17, 0, 440, 117.333];
  const list = new V("SBDockIconListView", stockFrame); const back = new V("UIView", plate); const dv = new V("SBDockView", dock);
  Object.assign(list, { isVertical: () => false, isEditing: () => false, centerForIconAtIndex_: i => [list.at[i] + icon / 2, 58], sp: [(440 - 2 * inset - 4 * icon) / 3, 0], iconSpacing() { return [...this.sp]; }, setIconSpacing_(v) { this.sp = [...v]; }, displayedModel: () => wrap(model), iconViewForIcon_: i => wrap(Object.assign(new V('UIView', [0,0,icon,icon]), { center: () => [list.at[model.ic.indexOf(i.__raw)] + icon / 2, 58] })), model: () => wrap(model), layout: () => wrap(layout), iconImageSize: () => [icon, icon], layoutIconsNow() { this.at = place(); }, setIconsNeedLayout() { } });
  Object.assign(dv, { dockListView: () => wrap(list), dockListViewFrame: () => [...stockFrame], backgroundView: () => wrap(back), layoutSubviews() { call(list, 'setFrame:', [[...stockFrame]]); const g = (440 - 2 * inset - config.n * icon) / (config.n - 1); call(list, 'setIconSpacing:', [[g, g]]); list.at = place(); } });
  // as iOS 26.5 and 27.0 do it: the gap is kept, and worked out for the stock width when the dock is laid out
  function place() { // centred with the unrounded gap, the icons a rounded one apart
 const s = Math.floor(list.sp[0] * 3 + 0.001) / 3, from = inset + (config.n - model.k) * (icon + list.sp[0]) / 2; return Array.from({ length: model.k }, (_, i) => i < config.n ? from + i * (icon + s) : null); }
  dv.subs = [back]; back.subs = [list]; back.sup = dv; list.sup = back; list.at = place();
  const cache = new Map();
  function call(o, sel, args) { const js = sel.replace(/:/g, "_"); const run = (...a) => o[js](...(a.length ? a : args)); const h = hooks[o.c + " " + sel]; return h ? h(wrap(o), run, ...args) : run(); }
  function wrap(o) { if (!o) return null; if (cache.has(o)) return new Proxy({}, cache.get(o)); const hd = { get(_, k) { if (k === "__raw") return o; if (k === Symbol.toPrimitive || k === "toString") return () => "<" + o.c + ">"; if (typeof k !== "string") return undefined;
      return (...a) => { const sel = k.endsWith("_") ? resolve(o.c, k, a.length) : k; if (!has(o.c, sel)) throw Error(`iOS has no -[${o.c} ${sel}]`); if ((sel.match(/:/g) || []).length !== a.length) throw Error(sel + ": wrong argument count"); sent[o.c + " " + sel] = 1; if (typeof o[sel.replace(/:/g, "_")] !== "function") throw Error("mock lacks " + o.c + " " + sel); return call(o, sel, a); }; } }; cache.set(o, hd); return new Proxy({}, hd); }
  function resolve(c, name, n) { const idx = [...name].map((ch, i) => ch === "_" ? i : -1).filter(i => i > 0); const pick = (from, left, s) => { if (!left) return has(c, s) ? s : null; for (let i = from; i < idx.length; i++) { const r = pick(i + 1, left - 1, s.slice(0, idx[i]) + ":" + s.slice(idx[i] + 1)); if (r) return r; } return null; }; return pick(0, n, name) || name.replace(/_/g, ":"); }
  const ctx = { log: (...a) => { if (/apart instead/.test(a.join(' '))) late++; logs.push(a.join(" ")); if (/Error/.test(a.join(" "))) throw Error(a.join(" ")); }, cls: n => n === "BSUIScrollView" ? wrap(new Scroll()) : wrap(box), views: n => n === "SBDockView" ? [wrap(dv)] : [], pref: k => prefs[k],
    hook: (c, s, f) => { if (!has(c, s)) throw Error(`hook: no -[${c} ${s}]`); hooks[c + " " + s] = f; return true; }, always: (c, s) => { if (!has(c, s)) throw Error('always: no ' + s); return () => {}; }, onPrefs: f => pf.push(f), onSwitch: f => sw.push(f), whenGone: (o, s, a) => gone.push([s, a]), after: (t, f) => timers.push(f), every() { throw Error("polling"); }, device: { duo: false, scale: 3 } };
  const start = () => vm.runInNewContext(fs.readFileSync(path.join(__dirname, "../source/tweaks/EndlessDock/tweak.js"), "utf8"), { ...ctx });
  const scroll = () => { const f = v => v instanceof Scroll ? v : v.subs.map(f).find(Boolean); return f(dv); };
  return { start, list, dv, model, config, scroll, logs, gone, sent, stockFrame, prefs, relay: () => call(dv, "layoutSubviews", []), store, home, later: () => { const t = timers; timers = []; t.forEach(f => f()); }, changed: n => { while (model.ic.length > n) model.ic.pop(); while (model.ic.length < n) model.ic.push(mk('b' + id++)); call(list, "setIconsNeedLayout", []); }, fire: () => pf.forEach(f => f()), toggle: b => sw.forEach(f => f(b)),
    swipe: x => { const s = scroll(); s.o = [Math.max(s.range()[0], Math.min(s.range()[1], x)), s.o[1]]; call(s, "_scrollViewDidEndDecelerating", []); },
    seen: () => { assert(config.n > model.k || model.k < 4, 'no free column'); const s = scroll(); return list.at.map(x => x + list.f[0] - s.o[0]).filter(x => x > -1 && x + icon <= s.f[2] + 1); } };
}
const P = (o = {}) => ({ shown: 4, scroll: "Snap to icon", bounce: true, ...o });
const close = (a, b) => assert(Math.abs(a - b) < 0.6, `${a} is not ${b}`);
const tests = {
  "four icons: positions are exactly the stock ones, no scrolling"() { const w = world({ icons: 4, prefs: P() }), before = [...w.list.at]; w.start(); w.list.at.forEach((x, i) => close(x + w.list.f[0], before[i] - 17)); assert.equal(w.scroll().enabled, false); close(w.scroll().o[0], w.scroll().range()[0]); },
  "two and three icons keep the stock layout"() { for (const n of [2, 3]) { const w = world({ icons: n, prefs: P() }), b = [...w.list.at]; w.start(); w.list.at.forEach((x, i) => close(x + w.list.f[0], b[i] - 17)); } },
  "dragging in a 5th icon makes the dock scroll, spacing unchanged"() { const w = world({ icons: 4, prefs: P() }); w.start(); const p = w.list.at[1] - w.list.at[0]; w.changed(5); assert.equal(w.model.g[0], 60); assert.equal(w.scroll().enabled, true); close(w.list.at[4] - w.list.at[3], p); const [a, b] = w.scroll().range(); close(b - a, p); },
  "24 icons: every one can be reached, four at a time"() { const w = world({ icons: 24, prefs: P() }); w.start(); const s = w.scroll(), [a, b] = s.range(), p = w.list.at[1] - w.list.at[0], met = new Set(); for (let k = 0; k <= 20; k++) { w.swipe(a + k * p); assert.equal(w.seen().length, 4); met.add(Math.round((s.o[0] - a) / p)); } assert.equal(met.size, 21); close(b - a, 20 * p); },
  "snap to icon lands on an icon"() { const w = world({ icons: 12, prefs: P() }); w.start(); const a = w.scroll().range()[0], p = w.list.at[1] - w.list.at[0]; w.swipe(a + 2.4 * p); close((w.scroll().o[0] - a) / p, 2); w.swipe(a + 2.6 * p); close((w.scroll().o[0] - a) / p, 3); },
  "full pages lands on a page, last page flush right"() { const w = world({ icons: 10, prefs: P({ scroll: "Full pages" }) }); w.start(); const [a, b] = w.scroll().range(), p = w.list.at[1] - w.list.at[0]; w.swipe(a + 3 * p); close((w.scroll().o[0] - a) / p, 4); w.swipe(a + 5.9 * p); close((w.scroll().o[0] - a) / p, 4); w.swipe(b); close(w.scroll().o[0], b); },
  "free scrolling is left where it stops"() { const w = world({ icons: 12, prefs: P({ scroll: "Free" }) }); w.start(); const a = w.scroll().range()[0]; w.swipe(a + 137); close(w.scroll().o[0], a + 137); },
  "SpringBoard laying the dock out again does not lose the scroll position"() { const w = world({ icons: 12, prefs: P() }); w.start(); const a = w.scroll().range()[0], p = w.list.at[1] - w.list.at[0]; w.swipe(a + 3 * p); const at = w.scroll().o[0]; w.relay(); w.relay(); close(w.scroll().o[0], at); assert(w.list.f[2] > 900); assert.equal(w.logs.filter(l => /added/.test(l)).length, 1); },
  "taking icons out at the right end moves back into range"() { const w = world({ icons: 12, prefs: P() }); w.start(); w.swipe(9999); w.changed(6); close(w.scroll().o[0], w.scroll().range()[1]); w.changed(4); close(w.scroll().o[0], w.scroll().range()[0]); },
  "five at once, changed while running"() { const w = world({ icons: 12, prefs: P() }); w.start(); w.prefs.shown = 5; w.fire(); assert.equal(w.seen().length, 5); },
  "switched off: stock dock back, no icon thrown out; on again works"() { const w = world({ icons: 9, prefs: P() }); w.start(); w.toggle(false); assert(!w.scroll()); assert.deepEqual(w.list.f, w.stockFrame); assert.equal(w.config.n, 4); assert.equal(w.model.k, 9); assert.equal(w.model.g[0], 60); w.toggle(true); assert.equal(w.seen().length, 4); },
  "five shown: evenly spread, nothing looks in from the side"() { const w = world({ icons: 12, prefs: P({ shown: 5 }) }); w.start(); const s = w.scroll(); w.swipe(3 * 81); const x = w.list.at.map(v => v + w.list.f[0] - s.o[0]); assert.equal(x.filter(v => v + 68 > 0.5 && v < 405.5).length, 5); close(x[3], 406 - (x[7] + 68)); },
  "changing the number shown keeps the first icon first"() { const w = world({ icons: 12, prefs: P() }); w.start(); w.swipe(3 * 96); w.prefs.shown = 5; w.fire(); close(w.scroll().o[0], 3 * 81); },
  "six do not fit: five are shown"() { const w = world({ icons: 12, prefs: P({ shown: 6 }) }); w.start(); assert.equal(w.seen().length, 5); },
  "SpringBoard laying out the dock with many columns does not squeeze the icons"() { const w = world({ icons: 12, prefs: P() }); w.start(); w.relay(); close(w.list.at[1] - w.list.at[0], 96); w.changed(11); w.relay(); close(w.list.at[1] - w.list.at[0], 96); assert.equal(w.seen().length, 4); },
  "icons squeezed by a late layout are spread again"() { const w = world({ icons: 9, prefs: P() }); w.start(); w.changed(8); w.list.at = w.list.at.map((x, i) => 700 + 17 * i); w.later(); close(w.list.at[1] - w.list.at[0], 96); },
  "the dock is written down, also after rearranging"() { const w = world({ icons: 7, prefs: P() }); w.start(); w.later(); assert.equal(w.store.v.length, 7); w.model.ic.reverse(); w.changed(7); w.later(); assert.equal(w.store.v[0], "a6"); },
  "after a respring the others come back, in order"() { const saved = ["a0","a1","a2","a3","x","folder:1","gone","y"]; const w = world({ icons: 4, prefs: P(), saved, page: ["p","y","x"] }); w.start(); assert.equal(w.model.ic.map(i => i.n).join(), "a0,a1,a2,a3,x,y"); assert.equal(w.home.ic.length, 1); assert.equal(w.seen().length, 4); close(w.scroll().range()[1], 2 * 96); },
  "a dock that was rearranged since is left alone"() { const w = world({ icons: 4, prefs: P(), saved: ["a1","a0","a2","a3","x"], page: ["x"] }); w.start(); assert.equal(w.model.k, 4); },
  "app restarted: the scroll view of the last run is reused"() { const w = world({ icons: 9, prefs: P() }); w.start(); w.config.n = 4; w.start(); const n = v => (v.c === "BSUIScrollView") + v.subs.reduce((s, x) => s + n(x), 0); assert.equal(n(w.dv), 1); assert.equal(w.config.n, 10); assert.equal(w.seen().length, 4); },
};
let bad = 0, used = new Set();
for (const [name, f] of Object.entries(tests)) try { f(); console.log("ok   " + name); } catch (e) { bad++; console.log("FAIL " + name + "\n     " + (e.stack || e).split("\n").slice(0, 4).join("\n     ")); }
console.log(bad ? bad + " failed" : `all ${Object.keys(tests).length} passed`); process.exit(bad ? 1 : 0);
