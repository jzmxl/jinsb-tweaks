// BadgeWords - the name under an icon turns into "3 emails", and the red badge goes. An idea of GoodGes, written anew.
//
// The words are a label of our own inside SpringBoard's label view, whose own content is hidden meanwhile. So iOS
// moves, fades and hides them together with the name, and nothing of the icon or of the layout is changed.
const TAG = 741002;                                      // marks our label, also one that an earlier run left behind
let on = true;

// ---- words ----
const WORDS = {
  "com.apple.MobileSMS": "text", "com.apple.mobilemail": "email", "com.apple.mobilephone": "missed call", "com.apple.facetime": "missed call",
  "com.apple.mobilecal": "event", "com.apple.reminders": "reminder", "com.apple.AppStore": "update", "com.apple.Preferences": "alert",
  "net.whatsapp.WhatsApp": "message", "net.whatsapp.WhatsAppSMB": "message", "ph.telegra.Telegraph": "message", "com.facebook.Messenger": "message",
  "org.whispersystems.signal": "message", "com.hammerandchisel.discord": "message", "com.tinyspeck.chatlyio": "message", "com.toyopagroup.picaboo": "snap",
  "com.google.Gmail": "email", "com.microsoft.Office.Outlook": "email", "com.yahoo.Aerogram": "email",
};
function plural(word) {
  if (/[^aeiou]y$/i.test(word)) return word.slice(0, -1) + "ies";
  return word + (/(s|x|z|ch|sh)$/i.test(word) ? "es" : "s");
}
let own = {};
function readOwn() {
  own = {};
  for (const part of String(pref("own") || "").split(/[;\n]/)) {
    const at = part.indexOf("=");
    if (at > 0 && part.slice(at + 1).trim()) own[part.slice(0, at).trim().toLowerCase()] = part.slice(at + 1).trim();
  }
}
// What is written under an icon with this badge; null: its name.
function wordsFor(icon, badge) {
  if (badge === null || badge === undefined || badge === "" || badge === 0 || badge === "0") return null;
  const id = String(icon.applicationBundleID() || ""), name = String(icon.displayName() || "").trim();
  let word = own[name.toLowerCase()] || own[id.toLowerCase()] || (pref("builtin") && WORDS[id]) || String(pref("word") || "").trim() || "notification";
  const text = String(badge).trim(), n = Number(text.replace(/[^0-9]/g, "")), counted = /^[0-9.,\s]+$/.test(text);
  let words;
  if (word.includes("{n}")) words = word.replace(/\{n\}/g, text);
  else {
    const [one, many] = word.split("/").map(s => s.trim());
    words = counted ? text + " " + (n === 1 ? one : many || plural(one)) : text;      // a badge can be a text too ("!", "NEW")
  }
  return pref("capital") ? words.replace(/[a-z\u00e0-\u00ff]/i, c => c.toUpperCase()) : words;
}

// ---- colours, as [red, green, blue] from 0 to 1 ----
const NAMED = { Red: "#FF3B30", Orange: "#FF9500", Yellow: "#FFCC00", Green: "#34C759", Teal: "#30B0C7", Blue: "#007AFF", Purple: "#AF52DE", Pink: "#FF2D55", White: "#FFFFFF", Black: "#000000" };
function hex(code) {
  let h = String(code || "").trim().replace(/^#/, "");
  if (/^[0-9a-f]{3}$/i.test(h)) h = h.replace(/./g, "$&$&");
  return /^[0-9a-f]{6}$/i.test(h) ? [0, 2, 4].map(i => parseInt(h.slice(i, i + 2), 16) / 255) : null;
}
function shade(hue, saturation, lightness) {             // HSL
  const a = saturation * Math.min(lightness, 1 - lightness);
  return [0, 8, 4].map(n => { const k = (n + hue * 12) % 12; return lightness - a * Math.max(-1, Math.min(k - 3, 9 - k, 1)); });
}
const light = c => { const [r, g, b] = c.map(v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)); return 0.2126 * r + 0.7152 * g + 0.0722 * b; };
const readable = c => light(c) > 0.3 ? [0, 0, 0] : [1, 1, 1];
const ui = c => cls("UIColor").colorWithRed_green_blue_alpha_(c[0], c[1], c[2], 1);

const hues = {};                                         // icon -> its hue, -1 for a grey one
function hueOf(view, icon) {
  const key = String(icon.uniqueIdentifier());
  if (key in hues) return hues[key];
  let hue = null;
  try {
    const image = icon.iconImageWithInfo_([60, 60, 2, 13]);
    const average = image && image.respondsToSelector_("pui_averageColor") ? image.pui_averageColor() : null;
    if (average) {
      const c = cls("CIColor").alloc().initWithColor_(average), rgb = [c.red(), c.green(), c.blue()];
      const max = Math.max(...rgb), min = Math.min(...rgb), d = max - min;
      if (d < 0.035) hue = -1;
      else { const [r, g, b] = rgb; hue = ((max === r ? (g - b) / d + 6 : max === g ? (b - r) / d + 2 : (r - g) / d + 4) % 6) / 6; }
    }
  } catch (e) { log("no colour for", key, String(e)); }
  if (hue === null) return -1;                           // not kept: the image may not have been there yet
  return hues[key] = hue;
}
// { fill, text }; fill is null for a look without a pill
function coloursFor(view, icon) {
  const style = pref("style"), choice = pref("colour");
  const fixed = choice === "My colour code" ? hex(pref("colourCode")) : NAMED[choice] ? hex(NAMED[choice]) : null;
  const settings = view.legibilitySettings(), darkText = !!settings && settings.style() === 2;      // iOS writes dark names on this wallpaper
  if (style === "Plain text") return { fill: null, text: darkText ? [0, 0, 0] : [1, 1, 1] };
  const hue = fixed ? 0 : hueOf(view, icon), s = hue < 0 ? 0 : 1;
  if (style === "Coloured text") return { fill: null, text: fixed || shade(Math.max(hue, 0), 0.85 * s, darkText ? 0.3 : 0.8) };
  const picked = pref("textColour"), text = picked === "My text code" ? hex(pref("textCode")) : NAMED[picked] ? hex(NAMED[picked]) : null;
  if (fixed) return { fill: fixed, text: text || readable(fixed) };
  return { fill: shade(Math.max(hue, 0), 0.75 * s, 0.82), text: text || shade(Math.max(hue, 0), 0.8 * s, 0.15) };
}

// ---- the label ----
function ourLabel(holder) {
  const old = holder.viewWithTag_(TAG);
  if (old) return old;
  const label = cls("UILabel").alloc().initWithFrame_([0, 0, 10, 10]);
  label.setTag_(TAG);
  label.setTextAlignment_(1);
  label.setAdjustsFontSizeToFitWidth_(true);
  label.setMinimumScaleFactor_(0.75);
  label.setUserInteractionEnabled_(false);
  label.layer().setMasksToBounds_(true);
  holder.addSubview_(label);
  return label;
}
function showContent(holder, ours, show) {               // the name that iOS drew
  for (const v of holder.subviews()) if (v.tag() !== TAG) {
    if (v.isHidden() === show) v.setHidden_(!show);
    if (!show) whenGone(v, "setHidden:", 0);
  }
}
function write(view, icon, holder, words) {
  const label = ourLabel(holder), { fill, text } = coloursFor(view, icon), icons = view.iconImageSize()[0];
  label.setFont_(view.displayedLabelFont());
  label.setText_(words);
  label.setTextColor_(ui(text));
  label.setBackgroundColor_(fill ? ui(fill) : null);
  label.setShadowColor_(fill ? null : cls("UIColor").colorWithWhite_alpha_(light(text) > 0.3 ? 0 : 1, 0.45));
  label.setShadowOffset_([0, 0.5]);
  const size = label.sizeThatFits_([1000, 40]), room = holder.bounds();
  const w = Math.min(Math.ceil(size[0]) + (fill ? 14 : 0), icons + 30), h = Math.max(Math.ceil(size[1]) + (fill ? 3 : 0), 1);
  label.setBounds_([0, 0, w, h]);
  label.setCenter_([room[2] / 2, room[3] / 2]);
  label.layer().setCornerRadius_(fill ? h / 2 : 0);
  if (label.isHidden()) label.setHidden_(false);
  whenGone(label, "setHidden:", 1);
}

const HOME = /Root|Dock|Folder/;
let busy = false;
function dress(view) {
  if (busy) return;
  busy = true;
  try {
    const icon = view.icon();
    const badge = on && icon ? icon.badgeNumberOrString() : null;
    let words = badge === null ? null : wordsFor(icon, badge);
    const place = words !== null || (on && pref("quiet")) || touchedDock ? String(view.location()) : "";
    if (/Dock/.test(place)) {
      const wanted = on && !!pref("dock") && words !== null;
      if (view.allowsLabelArea() !== wanted && (wanted || touchedDock)) { touchedDock = true; view.setAllowsLabelArea_(wanted); whenGone(view, "setAllowsLabelArea:", 0); }
      if (!wanted) words = null;
    }
    const holder = view.labelView();
    if (holder) {
      const quiet = on && words === null && !!pref("quiet") && HOME.test(place);
      if (words !== null) write(view, icon, holder, words);
      else { const old = holder.viewWithTag_(TAG); if (old && !old.isHidden()) old.setHidden_(true); }
      showContent(holder, TAG, words === null && !quiet);
    }
    const red = view.accessoryView();
    if (red && red.respondsToSelector_("isIconBadgeView") && red.isIconBadgeView()) {
      const how = pref("badges"), hide = on && (how === "Hide all" || (how !== "Keep" && words !== null && !!holder));
      if (red.isHidden() !== hide) red.setHidden_(hide);
      if (hide) whenGone(red, "setHidden:", 0);
    }
  } finally { busy = false; }
}
let touchedDock = false;

function dressAll() { readOwn(); for (const view of views("SBIconView")) dress(view); }

// iOS made or changed a name; iOS made, changed or removed a badge.
hook("SBIconView", "_updateLabelAnimated:", (self, orig, animated) => { orig(animated); dress(self); });
hook("SBIconView", "_updateAccessoryViewAnimated:", (self, orig, animated) => { orig(animated); dress(self); });

dressAll();
onPrefs(dressAll);
onSwitch(now => { on = now; dressAll(); });
