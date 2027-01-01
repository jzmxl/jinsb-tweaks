// BadgeWords in the real Home Screen of the iOS simulator. What SpringBoard shows is asked through the stand-in.
const fs = require("fs"), { spawnSync } = require("child_process"), R = "/tmp/sbrig/", U = process.env.UDID; let bad = 0;
const nap = s => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, s * 1000);
const sim = (args, env) => { const r = spawnSync("xcrun", ["simctl", ...args], { timeout: 25000, env: { ...process.env, ...env }, encoding: "utf8" }); return r.status === 0 ? "" : "simctl " + args[0] + ": " + (r.error || r.stderr); };
const shot = n => { const e = sim(["io", U, "screenshot", "--type=png", R + "shots/" + n + ".png"]); if (e) console.log(e); };
let dead = 0;
function js(code) { if (dead > 2) return "SKIPPED"; fs.rmSync(R + "out.txt", { force: true }); fs.writeFileSync(R + "cmd.tmp", "{" + code + "}"); fs.renameSync(R + "cmd.tmp", R + "cmd.js"); for (let i = 0; i < 150; i++) { if (fs.existsSync(R + "out.txt")) { dead = 0; return fs.readFileSync(R + "out.txt", "utf8"); } nap(0.1); } dead++; return "NO ANSWER"; }
const say = (...a) => console.log(...a), check = (n, ok, d = "") => { if (!ok) bad++; say((ok ? "ok    " : "FAIL  ") + n + (d ? "   [" + d + "]" : "")); };
const ALL = "const all=views('SBIconView').filter(v=>/Root|Dock/.test(String(v.location())));", A = "com.apple.";
// our words, "=" for the name iOS drew, "" for nothing | is the red badge there
const under = id => js(ALL + `const v=all.find(v=>String(v.icon().uniqueIdentifier())==='${id}'); if(!v) 'no view'; else { const h=v.labelView(), o=h&&h.viewWithTag_(741002), r=v.accessoryView(); (o&&!o.isHidden() ? o.text() : h&&h.subviews().some(s=>s.tag()!==741002&&!s.isHidden()) ? '=' : '')+'|'+(r&&!r.isHidden() ? 'red' : '-'); }`);
const is = (name, id, want) => { const got = under(id); check(name, got === want, got); };
const MAN = "const man=cls('SBIconController').sharedInstance().iconManager();";
const badge = (id, n) => js(MAN + `man.iconModel().leafIconForIdentifier_('${id}').setOverrideBadgeNumberOrString_(${n})`);
const real = (id, n) => js(`cls('SBApplicationController').sharedInstance().applicationWithBundleIdentifier_('${id}').setBadgeValue_(${n}); 'set'`);
const places = () => js(ALL + "all.map(v=>v.icon().uniqueIdentifier()+v.frame().map(Math.round)).join(';')");
const pref = (k, v) => js(`rigPref('${k}', ${JSON.stringify(v)})`), home = () => { const e = sim(["launch", U, "com.apple.springboard"]); if (e) say(e); nap(2); };
const page = n => { const r = js(MAN + `const c=man.rootFolderController(); c.setCurrentPageIndex_animated_(${n}, false); 'page '+c.currentPageIndex()`); nap(1); return r; };
const tap = text => js(`let hit=null; for (const l of views('UILabel')) if (String(l.text())==='${text}') hit=l; let r='not found'; if (hit) { r='no button'; for (let v=hit; v; v=v.superview()) if (v.accessibilityActivate()) { r='tapped'; break; } } r`);

say("first page: " + page(0));
say("Badger: " + (sim(["launch", U, "com.rig.badger"], { SIMCTL_CHILD_BADGE: "3" }) || "opened")); nap(4); shot("09-question"); say("Allow: " + tap("Allow")); nap(2); home();
for (const [id, n] of [["mobilecal", 2], ["Preferences", 1], ["reminders", 5], ["news", 12], ["Health", 1], ["DocumentsApp", 128], ["MobileSMS", 3], ["Maps", 4]]) badge(A + id, n);
say("badge set the way apps do: " + real("com.apple.Fitness", 6)); nap(1); page(0); shot("10-before"); const p0 = places();
say("start: " + js("rigStart()")); nap(1); shot("11-pills");
check("no icon moved", p0 === places() && p0.length > 200);
is("Calendar", A + "mobilecal", "2 events|-"); is("Reminders", A + "reminders", "5 reminders|-"); is("an app without a badge keeps its name", A + "Passbook", "=|-"); is("the dock keeps its badge", A + "MobileSMS", "|red");
is("badge set the way apps do", "com.apple.Fitness", "6 notifications|-"); say("Badger's own badge: " + under("com.rig.badger"));
say("colours:\n  " + js(ALL + "all.filter(v=>v.labelView()&&v.labelView().viewWithTag_(741002)).map(v=>v.icon().displayName()+' '+v.labelView().viewWithTag_(741002).backgroundColor()+' '+v.labelView().viewWithTag_(741002).frame().map(x=>Math.round(x*10)/10)).join('\\n  ')"));
say("other page: " + page(1)); shot("12-page-2"); page(2); shot("13-page-3"); page(0);

real("com.apple.Fitness", 7); nap(1); is("a badge counts up", "com.apple.Fitness", "7 notifications|-"); real("com.apple.Fitness", 0); nap(1); is("read: the name is back", "com.apple.Fitness", "=|-"); real("com.apple.Fitness", 1); nap(1); is("a first badge", "com.apple.Fitness", "1 notification|-");
sim(["launch", U, A + "Preferences"]); nap(3); shot("20-app-open"); home(); is("back from an app", A + "Preferences", "1 alert|-"); shot("21-back");
say("edit mode: " + js(MAN + "man.setEditing_(true); man.isEditing()")); nap(2); shot("22-edit"); is("in edit mode", A + "reminders", "5 reminders|-"); js(MAN + "man.setEditing_(false)"); nap(2); is("after edit mode", A + "reminders", "5 reminders|-");
say("folder: " + js(MAN + "const f=views('SBIconView').map(v=>v.icon()).find(i=>i&&i.isFolderIcon()&&String(i.displayName())==='Utilities'); f.folder().lists()[0].icons()[0].setOverrideBadgeNumberOrString_(2); String(f.badgeNumberOrString())")); nap(1);
say("under the folder: " + js(ALL + "const v=all.find(v=>v.icon().isFolderIcon()); const o=v.labelView().viewWithTag_(741002); o&&!o.isHidden()?o.text():'its name'")); shot("23-folder");
say("open folder: " + js(MAN + "const f=views('SBIconView').map(v=>v.icon()).find(i=>i&&i.isFolderIcon()); man.openFolderIcon_animated_withCompletion_(f, false, null); 'asked'")); nap(2); shot("24-folder-open"); home(); home();
say("time in hooks so far: " + js("rigStats()")); const t = js("rigStats()"); for (let i = 0; i < 6; i++) page(i % 3); say("after turning six pages: " + js("rigStats()")); page(0);

pref("dock", true); nap(1); shot("30-dock-words"); is("words in the dock", A + "MobileSMS", "3 texts|-"); pref("dock", false); nap(1); is("dock badge back", A + "MobileSMS", "|red"); shot("31-dock-off"); check("no icon moved by the dock setting", p0 === places());
pref("style", "Coloured text"); nap(1); shot("32-coloured"); pref("style", "Plain text"); nap(1); shot("33-plain"); pref("style", "Pill");
pref("quiet", true); nap(1); shot("34-quiet"); is("quiet: no name without news", A + "mobileslideshow", "|-"); pref("quiet", false); nap(1); is("names back", A + "mobileslideshow", "=|-");
pref("colour", "Red"); pref("own", "Reminders = {n} to do; News = story"); pref("capital", true); nap(1); shot("35-own-words"); is("own word", A + "news", "12 Stories|-"); is("own text", A + "reminders", "5 To do|-");
pref("colour", "Match the icon"); pref("own", ""); pref("capital", false); sim(["ui", U, "appearance", "dark"]); nap(4); shot("36-dark"); is("dark mode", A + "reminders", "5 reminders|-"); sim(["ui", U, "appearance", "light"]); nap(2);
js("rigSwitch(false)"); nap(1); shot("40-off"); is("switched off: name and red badge", A + "reminders", "=|red"); js("rigSwitch(true)"); nap(1); is("on again", A + "reminders", "5 reminders|-");
js("rigDie()"); nap(1); shot("41-jinsb-closed"); is("jinsb closed: name and red badge", A + "reminders", "=|red"); check("every icon where it was", p0 === places());
say("start again: " + js("rigStart()")); nap(1); is("jinsb opened again", A + "reminders", "5 reminders|-"); shot("42-again");
say("log:\n  " + fs.readFileSync(R + "log.txt", "utf8").split("\n").filter(l => /ERROR|CRASH|no colour|not exist|SHIM|JS/.test(l)).slice(0, 25).join("\n  ")); say(bad ? bad + " FAILED" : "all passed"); process.exit(bad ? 1 : 0);
