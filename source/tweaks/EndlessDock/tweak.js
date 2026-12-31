// EndlessDock - a dock that holds as many icons as you like and scrolls sideways.
//
// The iPhone dock (looked at on iOS 26.5 and 27.0) is SBDockView > glass > SBDockIconListView, and four is written down
// twice: in the list model's grid size and in the list layout's column count. The model gets a wider grid. The icon
// list is put into a scroll view and made one icon pitch wider per extra icon, so SpringBoard itself lays the icons
// out, with the stock spacing.
//
// The scroll view fills the glass and its content has the same coordinates, so the frame that SBDockView gives its
// list is right as it is, also when this app is gone.
const ROOM = 60;                 // icons the dock accepts
const TAG = 741001;              // marks our scroll view, also one that an earlier run left behind
const stock = {};                // layout configuration -> its own column count
let on = true;
let applying = false;

const shownNow = () => Math.max(3, Math.min(6, Math.round(Number(pref("shown")) || 4)));
const near = (a, b) => Math.abs(a - b) < 0.5;
const same = (a, b) => a.every((v, i) => near(v, b[i]));

function scrollerOf(dock) {
  const v = dock.viewWithTag_(TAG);
  return v && v.superview() ? v : null;
}

function configOf(list) {
  const config = list.layout().layoutConfiguration();
  const key = String(config.hash());
  if (!(key in stock)) {
    const columns = config.numberOfPortraitColumns();
    stock[key] = columns >= 3 && columns <= 6 ? columns : 4;
    whenGone(config, "setNumberOfPortraitColumns:", stock[key]);
  }
  return { config, columns: stock[key] };
}

function relayout(list) {
  list.setIconsNeedLayout();
  list.layoutIconsNow();
}

function makeScroller(host, list) {
  const scroller = cls("BSUIScrollView").alloc().initWithFrame_(host.bounds());
  scroller.setTag_(TAG);
  scroller.setShowsHorizontalScrollIndicator_(false);
  scroller.setShowsVerticalScrollIndicator_(false);
  scroller.setContentInsetAdjustmentBehavior_(2);         // never
  scroller.setScrollsToTop_(false);
  scroller.setClipsToBounds_(true);
  host.insertSubview_aboveSubview_(scroller, list);
  scroller.addSubview_(list);
  log("scroll view added");
  return scroller;
}

// What the dock should look like now. Everything is compared first: nothing is sent when nothing changes.
function apply(dock) {
  if (applying) return;
  applying = true;
  try {
    const list = dock.dockListView();
    if (!list) return;
    if (!on || list.isVertical()) { restore(dock, list); return; }

    const model = list.model();
    const grid = model.gridSize();
    if (grid[0] < ROOM && grid[1] === 1) model.setGridSize_([ROOM, 1]);

    const { config } = configOf(list);
    const shown = shownNow();
    const count = model.numberOfIcons();
    const columns = Math.max(count, shown);
    const frame = dock.dockListViewFrame();               // where the stock dock has its list
    const insets = config.portraitLayoutInsets();
    const icon = list.iconImageSize()[0];
    const pitch = (frame[2] - insets[1] - insets[3] - icon) / (shown - 1);
    if (!(pitch > 0)) { log("no room for", shown, "icons in", frame); return; }

    const scroller = scrollerOf(dock) || makeScroller(list.superview(), list);
    const plate = scroller.superview().bounds();
    if (!same(scroller.frame(), plate)) scroller.setFrame_(plate);
    const extra = (columns - shown) * pitch;
    const size = [plate[2] + extra, plate[3]];
    if (!same(scroller.contentSize(), size)) scroller.setContentSize_(size);

    const bounce = !!pref("bounce");
    scroller.setAlwaysBounceHorizontal_(false);
    scroller.setBounces_(bounce);
    scroller.setScrollEnabled_(extra > 0);
    scroller.setDecelerationRate_(pref("scroll") === "Free" ? 0.998 : 0.99);

    const wide = [frame[0], frame[1], frame[2] + extra, frame[3]];
    const columnsChanged = config.numberOfPortraitColumns() !== columns;
    if (columnsChanged) config.setNumberOfPortraitColumns_(columns);
    const frameChanged = !same(list.frame(), wide);
    if (frameChanged) list.setFrame_(wide);
    if (columnsChanged || frameChanged) relayout(list);

    // an icon was taken out while the dock was at its right end
    const at = scroller.contentOffset();
    const x = Math.max(0, Math.min(extra, at[0]));
    if (!scroller.isTracking() && !scroller.isDecelerating() && (!near(at[0], x) || !near(at[1], 0)))
      scroller.setContentOffset_([x, 0]);
    state = { extra, pitch, shown };
  } finally { applying = false; }
}
let state = null;

// The stock dock again. The model keeps its room: taking it away would make SpringBoard throw icons out of the dock.
function restore(dock, list) {
  const scroller = scrollerOf(dock);
  if (!scroller) return;
  const { config, columns } = configOf(list);
  config.setNumberOfPortraitColumns_(columns);
  scroller.superview().insertSubview_aboveSubview_(list, scroller);
  scroller.removeFromSuperview();
  list.setFrame_(dock.dockListViewFrame());
  relayout(list);
  state = null;
  log("stock dock restored");
}

function applyAll() { for (const dock of views("SBDockView")) apply(dock); }

// SpringBoard lays its dock out (start, rotation, another wallpaper ...) and gives the list its stock frame.
hook("SBDockView", "layoutSubviews", (self, orig) => { orig(); apply(self); });

// An icon came or went. The list view of the dock is asked for a layout then.
hook("SBDockIconListView", "setIconsNeedLayout", (self, orig) => {
  orig();
  if (applying) return;
  const scroller = self.superview();
  if (!scroller || scroller.tag() !== TAG) return;
  let v = scroller.superview();
  while (v && !v.respondsToSelector_("dockListView")) v = v.superview();
  if (v) apply(v);
});

// Where a swipe comes to rest.
function settle(scroller) {
  if (!on || !state || scroller.tag() !== TAG || pref("scroll") === "Free") return;
  const step = pref("scroll") === "Full pages" ? state.pitch * state.shown : state.pitch;
  const from = scroller.contentOffset()[0];
  if (from <= 0 || from >= state.extra) return;           // at an end, or bouncing back to it
  const to = Math.min(state.extra, Math.round(from / step) * step);
  if (!near(from, to)) scroller.setContentOffset_animated_([to, 0], true);
}
hook("BSUIScrollView", "_scrollViewDidEndDecelerating", (self, orig) => { orig(); settle(self); });
hook("BSUIScrollView", "_scrollViewDidEndDraggingWithDeceleration:", (self, orig, more) => { orig(more); if (!more) settle(self); });

applyAll();
onPrefs(applyAll);
onSwitch(now => { on = now; applyAll(); });
