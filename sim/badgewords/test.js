// BadgeWords in the real Home Screen of the iOS simulator. What SpringBoard shows is asked through the stand-in.
const fs = require("fs"), { spawnSync } = require("child_process"), R = "/tmp/sbrig/", U = process.env.UDID; let bad = 0;
const nap = s => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, s * 1000);
const sim = (args, env) => { const r = spawnSync("xcrun", ["simctl", ...args], { timeout: 15000, env: { ...process.env, ...env }, encoding: "utf8" }); return r.status === 0 ? "" : "simctl " + args[0] + ": " + (r.error || r.stderr); };
let slow = 0;
const shot = n => { if (slow < 2) { const e = sim(["io", U, "screenshot", "--type=png", R + "shots/" + n + ".png"]); if (!e) return; slow++; say(e.slice(0, 80)); } say("picture " + n + " from inside: " + js(`rigShot('${n}')`)); };
let dead = 0, stalls = 0; const t0 = Date.now(), clock = () => Math.round((Date.now() - t0) / 1000) + "s";
function js(code) { if (dead > 2) return "SKIPPED"; fs.rmSync(R + "out.txt", { force: true }); fs.writeFileSync(R + "cmd.tmp", "{" + code + "}"); fs.renameSync(R + "cmd.tmp", R + "cmd.js"); for (let i = 0; i < 300; i++) { if (fs.existsSync(R + "out.txt")) { dead = 0; return fs.readFileSync(R + "out.txt", "utf8"); } nap(0.1); } dead++; if (dead === 1) { const pid = (spawnSync("pgrep", ["-x", "SpringBoard"], { encoding: "utf8" }).stdout || "").trim().split("\n").pop(); spawnSync("sample", [pid, "3", "-mayDie", "-file", R + "stall-" + (++stalls) + ".txt"], { timeout: 60000 }); say("STALLED " + clock() + " at: " + code.slice(0, 160)); } return "NO ANSWER"; }
const say = (...a) => console.log(...a), check = (n, ok, d = "") => { if (!ok) bad++; say((ok ? "ok    " : "FAIL  ") + n + (d ? "   [" + d + "]" : "") + "  " + clock()); };
const ALL = "const all=views('SBIconView').filter(v=>/Root|Dock/.test(String(v.location())));", A = "com.apple.";
// our words, "=" for the name iOS drew, "" for nothing | is the red badge there
const under = id => js(ALL + `const v=all.find(v=>String(v.icon().uniqueIdentifier())==='${id}'); if(!v) 'no view'; else { const h=v.labelView(), o=h?h.viewWithTag_(741002):v.viewWithTag_(741003), r=v.accessoryView(); (o&&!o.isHidden() ? o.text()+(c=>Math.abs(c[0]-34)>1.5||c[1]<77||c[1]>85?' AT '+c.map(Math.round):'')(o.superview().convertPoint_toView_(o.center(),v)) : h&&h.subviews().some(s=>s.tag()!==741002&&!s.isHidden()) ? '=' : '')+'|'+(r&&!r.isHidden() ? 'red' : '-'); }`);
const is = (name, id, want) => { const got = under(id); check(name, got === want, got); };
const MAN = "const man=cls('SBIconController').sharedInstance().iconManager();";
const badge = (id, n) => js(MAN + `man.iconModel().leafIconForIdentifier_('${id}').setOverrideBadgeNumberOrString_(${n})`);
const real = (id, n) => js(`cls('SBApplicationController').sharedInstance().applicationWithBundleIdentifier_('${id}').setBadgeValue_(${n}); 'set'`);
const places = () => js(ALL + "all.map(v=>v.icon().uniqueIdentifier()+'@'+v.frame().map(Math.round)).join(';')");
const still = n => { const was = new Map(p0.split(";").map(x => x.split("@"))); let same = 0, moved = []; for (const [id, at] of places().split(";").map(x => x.split("@"))) if (was.has(id)) was.get(id) === at ? same++ : moved.push(id + " " + was.get(id) + " -> " + at); check(n, same > 8 && !moved.length, same + " in place" + moved.join(", ")); };
const pref = (k, v) => js(`rigPref('${k}', ${JSON.stringify(v)})`), home = () => { const e = sim(["launch", U, "com.apple.springboard"]); if (e) say(e); nap(2); };
let P = [101, 102];
const turn = i => { js(MAN + `man.rootFolderController().setCurrentPageIndex_animated_(${i}, false)`); nap(1.5); }, sees = id => under(id) !== "no view";
const first = (fromApp) => { if (fromApp) home(); turn(P[0]); }, second = () => turn(P[1]);

js(MAN + "man.setEditing_(false)"); first(); say("first page shown: " + sees(A + "mobilecal"));
for (const [id, n] of [["mobilecal", 2], ["Preferences", 1], ["reminders", 5], ["news", 12], ["Health", 1], ["DocumentsApp", 128], ["MobileSMS", 3], ["Maps", 4]]) badge(A + id, n);
say("badge set the way apps do: " + real(A + "Passbook", 6)); nap(1); shot("10-before"); const p0 = places();
// the tweak's own time in a hook, without what iOS does in the original method
js("globalThis.rigOwn={n:0,ms:0,worst:0}; globalThis.hook=(c,x,f)=>__hook(c,x,(self,orig,...a)=>{ const t=Date.now(); let ios=0; const o=(...b)=>{ const u=Date.now(); try { return orig(...b); } finally { ios+=Date.now()-u; } }; try { return f(self,o,...a); } finally { const m=Date.now()-t-ios; rigOwn.n++; rigOwn.ms+=m; rigOwn.worst=Math.max(rigOwn.worst,m); } }); 0");
say("start: " + js("rigStart()")); nap(1); shot("11-pills"); still("no icon moved");
is("Calendar", A + "mobilecal", "2 events|-"); is("an app without a badge keeps its name", A + "mobileslideshow", "=|-"); is("the dock keeps its badge", A + "MobileSMS", "|red"); is("badge set the way apps do", A + "Passbook", "6 notifications|-");
if (!/folders/.test(process.argv[2])) {
second(); is("second page", A + "reminders", "5 reminders|-"); is("long words", A + "DocumentsApp", "128 notifications|-"); shot("12-page-2");
first();
say("main colours: " + js("views('SBIconView').map(v=>[v,v.icon()]).filter(x=>x[1]&&/Health|mobilecal|Preferences/.test(String(x[1].uniqueIdentifier()))).map(([v,i])=>{const a=Date.now(), m=i.iconImageWithInfo_(v.iconImageInfo()), d=m?m._lp_dominantColors():null; return i.displayName()+' '+(Date.now()-a)+'ms '+(d?d.map(String).join(' '):'none')}).join(' | ')"));
say("colours:\n  " + js(ALL + "all.filter(v=>v.labelView()&&v.labelView().viewWithTag_(741002)).map(v=>v.icon().displayName()+' '+v.labelView().viewWithTag_(741002).backgroundColor()+' '+v.labelView().viewWithTag_(741002).frame().map(x=>Math.round(x*10)/10)).join('\\n  ')"));

real(A + "Passbook", 7); nap(1); is("a badge counts up", A + "Passbook", "7 notifications|-"); real(A + "Passbook", 0); nap(1); is("read: the name is back", A + "Passbook", "=|-"); real(A + "Passbook", 1); nap(1); is("a first badge", A + "Passbook", "1 notification|-");
say("edit mode: " + js(MAN + "man.setEditing_(true); man.isEditing()")); nap(2); shot("22-edit"); is("in edit mode", A + "Preferences", "1 alert|-"); js(MAN + "man.setEditing_(false)"); nap(2); first(); is("after edit mode", A + "Preferences", "1 alert|-");
const t = js("rigStats()+'; own '+rigOwn.ms+' ms, worst '+rigOwn.worst+' ms'"); for (let i = 0; i < 3; i++) { second(); turn(P[0]); } first(); say("hooks: " + t + "; after turning six pages: " + js("rigStats()+'; own '+rigOwn.ms+' ms, worst '+rigOwn.worst+' ms'"));

pref("dock", true); nap(1); shot("30-dock-words"); is("words in the dock", A + "MobileSMS", "3 texts|-"); pref("dock", false); nap(1); is("dock badge back", A + "MobileSMS", "|red"); still("no icon moved by the dock setting");
pref("style", "Coloured text"); nap(1); shot("32-coloured"); pref("style", "Plain text"); nap(1); shot("33-plain"); pref("style", "Pill");
pref("quiet", true); nap(1); shot("34-quiet"); is("quiet: no name without news", A + "mobileslideshow", "|-"); pref("quiet", false); nap(1); is("names back", A + "mobileslideshow", "=|-");
pref("colour", "Red"); pref("own", "Calendar = {n} to do; News = story"); pref("capital", true); nap(1); shot("35-own-words"); is("own word", A + "news", "12 Stories|-"); is("own text", A + "mobilecal", "2 To do|-");
pref("colour", "Match the icon"); pref("own", ""); pref("capital", false); nap(1);
js("rigSwitch(false)"); nap(1); shot("40-off"); is("switched off: name and red badge", A + "news", "=|red"); second(); is("switched off on the other page too", A + "reminders", "=|red"); shot("41-off-page-2"); js("rigSwitch(true)"); nap(1); is("on again", A + "reminders", "5 reminders|-"); first(); is("on again on the first page", A + "news", "12 notifications|-");
js("rigDie()"); nap(1); shot("42-jinsb-closed"); is("jinsb closed: name and red badge", A + "news", "=|red"); second(); is("jinsb closed, other page", A + "reminders", "=|red"); first(); still("every icon where it was");
say("start again: " + js("rigStart()")); nap(1); is("jinsb opened again", A + "news", "12 notifications|-");
sim(["launch", U, A + "Preferences"]); nap(4); shot("50-app-open"); first(true); is("back from an app", A + "Preferences", "1 alert|-"); shot("51-back");
say(sim(["ui", U, "appearance", "dark"])); nap(5); shot("52-dark"); is("dark mode", A + "news", "12 notifications|-");
} else {
sim(["ui", U, "appearance", "light"]); nap(3);

// folders and edit mode, with the tweak and then without it: a stall must not come from the tweak
const folder = "const v=views('SBIconView').find(v=>v.icon()&&v.icon().isFolderIcon()&&/Root/.test(String(v.location())));";
function folders(tag) {
  const T = Date.now(), lap = n => say("  " + tag + " " + n + ": " + ((Date.now() - T) / 1000).toFixed(1) + "s, " + js("rigStats()+'; own '+rigOwn.ms+' ms, worst '+rigOwn.worst+' ms'"));
  first(); second(); lap("second page"); say("  badge inside: " + js(folder + "const id=String(v.icon().folder().lists()[0].icons()[0].uniqueIdentifier()); cls('SBApplicationController').sharedInstance().applicationWithBundleIdentifier_(id).setBadgeValue_(2); id+' folder badge '+v.icon().badgeNumberOrString()")); nap(1);
  js(folder + "v.icon().setOverrideBadgeNumberOrString_(2)"); nap(1); say("  under the folder: " + js(folder + "const o=v.labelView().viewWithTag_(741002); const t=o&&!o.isHidden()?o.text():'its name'; t")); shot("60-" + tag + "-folder");
  js(MAN + folder + "man.iconTapped_(v); 'asked'"); lap("open"); nap(4); shot("61-" + tag + "-folder-open"); lap("opened");
  say("  inside: " + js("const mid=(v,o)=>{const c=o.superview().convertPoint_toView_(o.center(),v); return ' at '+c.map(Math.round)}; views('SBIconView').filter(v=>/Folder/.test(String(v.location()))).map(v=>{const h=v.labelView(),o=h&&h.viewWithTag_(741002); return v.icon().displayName()+'='+(o&&!o.isHidden()?o.text()+mid(v,o):'name')}).join(', ')"));
  js(MAN + "man.setEditing_(true); 'asked'"); nap(3); lap("edit mode in the folder"); shot("62-" + tag + "-folder-edit"); js(MAN + "man.setEditing_(false); 'asked'"); nap(2); lap("edit mode off"); js(MAN + "man.closeFolderAnimated_withCompletion_(true, null); 'asked'"); nap(3); lap("closed"); first(); lap("first page"); shot("63-" + tag + "-after");
}
if (dead > 2) say("no folder test: SpringBoard did not answer"); else folders("with"); is("after the folder", A + "news", "12 notifications|-");
say("restart without the tweak"); dead = 0; spawnSync("bash", ["-c", ". sim/rig.sh; sb_restart"], { timeout: 150000 }); nap(5); js("globalThis.rigOwn={n:0,ms:0,worst:0}; 0"); folders("without");
}
const errors = fs.readFileSync(R + "log.txt", "utf8").split("\n").filter(l => /JS ERROR|CRASH|no colour|does not exist|not supported/.test(l)); check("no errors", !errors.length, errors.length + "");
say("log:\n  " + fs.readFileSync(R + "log.txt", "utf8").split("\n").filter(l => /ERROR|CRASH|no colour|not exist|SHIM|JS/.test(l)).slice(0, 25).join("\n  ")); say(bad ? bad + " FAILED" : "all passed"); process.exit(bad ? 1 : 0);
