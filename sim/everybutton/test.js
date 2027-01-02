// Every Button in the real SpringBoard of the iOS simulator. It has no such buttons, so presses are played to the methods that
// the buttons of an iPhone call; what the actions do is real.
const fs = require("fs"), { spawnSync } = require("child_process"), R = "/tmp/sbrig/", U = process.env.UDID, t0 = Date.now(), PART = process.argv[2] || "presses"; let bad = 0, stalls = 0;
const nap = s => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, s * 1000), clock = () => Math.round((Date.now() - t0) / 1000) + "s", say = (...a) => console.log(...a);
const check = (n, ok, d = "") => { if (!ok) bad++; say((ok ? "ok    " : "FAIL  ") + n + (d !== "" ? "   [" + d + "]" : "") + "  " + clock()); };
const log = () => { try { return fs.readFileSync(R + "log.txt", "utf8"); } catch { return ""; } }, pid = () => (log().match(/in SpringBoard, pid (\d+)/g) || []).length;
function js(code) { fs.rmSync(R + "out.txt", { force: true }); fs.writeFileSync(R + "cmd.tmp", "{" + code + "}"); fs.renameSync(R + "cmd.tmp", R + "cmd.js"); for (let i = 0; i < 250; i++) { if (fs.existsSync(R + "out.txt")) return fs.readFileSync(R + "out.txt", "utf8"); nap(0.1); }
  const p = (spawnSync("pgrep", ["-x", "SpringBoard"], { encoding: "utf8" }).stdout || "").trim().split("\n").pop(); if (stalls++ < 3) spawnSync("sample", [p, "3", "-mayDie", "-file", R + "stall-" + stalls + ".txt"], { timeout: 60000 });
  say("STALLED " + clock() + " at: " + code.slice(0, 140)); for (let i = 0; i < 900; i++) { if (fs.existsSync(R + "out.txt")) { say("  went on " + clock()); return fs.readFileSync(R + "out.txt", "utf8"); } nap(0.1); } return "NO ANSWER"; }
const sim = args => { const r = spawnSync("xcrun", ["simctl", ...args], { timeout: 20000, encoding: "utf8" }); return r.status === 0 ? "" : "simctl " + args[0] + ": " + (r.error || r.stderr); };
const shot = n => { const e = sim(["io", U, "screenshot", "--type=png", R + "shots/" + n + ".png"]); if (e) say(e.slice(0, 90)); };
const pkg = JSON.parse(fs.readFileSync(R + "package.json")), TRIGGERS = pkg.prefs.filter(p => p.kind === "choice").map(p => p.key), ACTIONS = pkg.prefs[0].options.filter(o => o !== "None");

say("device: " + js("device.model+' '+device.system"));
// ---- 1. everything the tweak asks of iOS ----
const SB = "SpringBoard", FIRST = PART === "presses", HOOKS = [["SBVolumeHardwareButton", "volumeIncreasePress:", "v"], ["SBVolumeHardwareButton", "volumeDecreasePress:", "v"], ["SBLockHardwareButton", "buttonDown:", "v"], ["SBLockHardwareButton", "singlePress:", "v"], ["SBLockHardwareButton", "doublePress:", "v"], ["SBLockHardwareButton", "triplePress:", "v"], ["SBLockHardwareButton", "longPress:", "v"], ["SBCombinationHardwareButtonActions", "performTakeScreenshotAction", "v"],
  ["SBActionHardwareButton", "performActionsForButtonDown:", "v"], ["SBActionHardwareButton", "performActionsForButtonLongPress:", "v"], ["SBActionHardwareButton", "performActionsForButtonUp:", "v"], ["SBSystemActionPreviewCoordinator", "showPreviewForAction:withContext:", "@"], ["SBSystemActionControl", "systemActionCoachingController:canPresentCoachingForAction:", "B"], ["SBCaptureHardwareButton", "_captureButtonGestureRecognizerAction:", "v"], [SB, "frontDisplayDidChange:", "v"]];
if (FIRST) for (const [c, s, t] of HOOKS) { const e = js(`rigEncoding('${c}','${s}')`); check("hook " + c + " " + s, e[0] === t, e); }
const USES = { [SB]: ["launchApplicationWithIdentifier:suspended:", "openURL:options:completionHandler:", "_accessibilityFrontMostApplication", "activeDisplayWindowScene", "embeddedDisplayWindowScene", "volumeControl", "ringerControl", "_simulateHomeButtonPressWithCompletion:", "_toggleSearch", "takeScreenshot", "_simulateLockButtonPress", "lockHardwareButton", "captureHardwareButton", "idleTimerGlobalCoordinator", "wifiManager", "airplaneModeController"],
  SBLockScreenManager: ["sharedInstance", "isUILocked"], SBBacklightController: ["sharedInstanceForMainDisplay", "screenIsOn"], SBApplicationController: ["sharedInstance", "allInstalledApplications", "applicationWithBundleIdentifier:"], SBApplication: ["displayName", "bundleIdentifier", "processState"], SBApplicationProcessState: ["isForeground"],
  SBCaptureHardwareButton: ["simulateClickActivationLaunchForBundleIdentifier:completion:", "_handleButtonDownAtTimestamp:isAccessibilityEvent:", "_handleButtonUpAtTimestamp:forDownTimestamp:isAccessibilityEvent:"], SBLockHardwareButton: ["buttonActions", "isButtonDown"], SBLockHardwareButtonActions: ["performSinglePressAction", "performDoublePressActions", "performTriplePressActions"], SBHardwareButtonService: ["sharedInstance", "hasConsumersForLockButtonDoublePressUp"],
  SBWindowScene: ["switcherController", "controlCenterController", "reachabilityController"], SBControlCenterController: ["isPresented", "presentAnimated:", "dismissAnimated:"], SBReachabilityController: ["toggleReachability"], SBCoverSheetPresentationManager: ["sharedInstanceForMainDisplay", "setCoverSheetPresented:animated:withCompletion:"], SBMainSwitcherControllerCoordinator: ["sharedInstance", "recentAppLayouts", "_deleteAppLayoutsMatchingBundleIdentifier:"], SBMediaController: ["sharedInstance", "togglePlayPauseForEventSource:", "changeTrack:eventSource:", "nowPlayingApplication"],
  SBUIFlashlightController: ["sharedInstance", "level", "setLevel:", "warmUp", "coolDown"], SBRingerControl: ["setRingerMuted:withFeedback:reason:clientType:"], SBVolumeControl: ["changeVolumeByDelta:"], SBMainWorkspace: ["sharedInstance", "presentPowerDownTransientOverlay"], SBOrientationLockManager: ["sharedInstance", "isUserLocked", "lock", "unlock"], SBTelephonyManager: ["sharedTelephonyManager", "incomingCallExists"], FBSystemService: ["sharedInstance", "terminateApplication:forReason:andReport:withDescription:completion:"],
  SiriSimpleActivationSource: ["activateFromSource:"], BrightnessSystemClient: ["setProperty:forKey:"], BluetoothManager: ["sharedInstance", "setEnabled:"], _PMLowPowerMode: ["sharedInstance", "setPowerMode:fromSource:"], UISUserInterfaceStyleMode: ["initWithDelegate:", "setModeValue:"], DNDModeAssertionService: ["serviceForClientIdentifier:", "activeModeAssertionWithError:", "takeModeAssertionWithDetails:error:"], MPMediaControls: ["present"], UIImpactFeedbackGenerator: ["initWithStyle:", "impactOccurred"],
  WFWorkflowRunnerClient: ["initWithDescriptor:runRequest:delegateQueue:", "start"], WFWorkflowRunRequest: ["initWithInput:presentationMode:", "setRunSource:"], WFWorkflowDatabaseRunDescriptor: ["initWithName:"] };
const lacks = []; let there = 0; if (FIRST) for (const [c, sels] of Object.entries(USES)) for (const s of sels) { const r = js(`rigHas('${c}','${s}')`); if (r === "yes" || r === "class") there++; else lacks.push(c + " " + s + ": " + r); }
if (FIRST) say("iOS has " + there + " of the " + (there + lacks.length) + " methods the tweak can use" + (lacks.length ? "; not in the simulator:\n  " + lacks.join("\n  ") : ""));
if (FIRST) for (const v of ["_inhibitActions", "_buttonActiveAssertion", "_systemActionPreviewingAssertion", "_systemActionPerformedInteractionAssertion"]) check("Action button field " + v, js(`rigIvar('SBActionHardwareButton','${v}')`) === "true");
check("Camera Control field _clickCountToActivateApp", js("rigIvar('SBCaptureHardwareButton','_clickCountToActivateApp')") === "true"); check("ringer field _ringerMuted", js("rigIvar('SBRingerControl','_ringerMuted')") === "true");

// ---- 2. the presses ----
const CAM = ["SBCaptureHardwareButton", "_captureButtonGestureRecognizerAction:"], UP = ["SBVolumeHardwareButton", "volumeIncreasePress:"], DOWN = ["SBVolumeHardwareButton", "volumeDecreasePress:"], LOCK = "SBLockHardwareButton", ACT = "SBActionHardwareButton";
function start() {                                       // after a restart of SpringBoard too
  for (const [c, s] of HOOKS.slice(0, 11).concat([CAM])) js(`rigRecord('${c}','${s}')`);
  js("globalThis.APP=()=>cls('UIApplication').sharedApplication(); globalThis.play=steps=>{ for(const [t,c,s,st,n] of steps) t?after(t,()=>rigPress(c,s,st,n||'')):rigPress(c,s,st,n||''); }; 0");
  return js("rigStart()");
}
const began = start(); check("the tweak starts", began === "started", began); nap(1);
const line = log().split("\n").filter(l => l.includes("hooks in place")).pop() || ""; check("all 15 hooks are in place", line.includes("15 hooks in place") && !line.includes("refused"), line.slice(0, 260));
const set = o => { js([...TRIGGERS.map(k => [k, "None"]), ...TRIGGERS.map(k => [k + "Target", ""]), ...Object.entries(o)].map(([k, v]) => `rigPref('${k}',${JSON.stringify(v)})`).join(";")); js("rigIOS()"); };
const taps = ([c, s], n, held = 0.06, gap = 0.1, at = 0) => { const a = []; for (let i = 0; i < n; i++) { a.push([at, c, s, 1], [at + held, c, s, 3]); at += held + gap; } return a; };
const act = (n, long) => { const a = []; let t = 0; for (let i = 0; i < n; i++) { a.push([t, ACT, "performActionsForButtonDown:", 1]); if (long) a.push([t += 0.5, ACT, "performActionsForButtonLongPress:", 1]); a.push([t += 0.06, ACT, "performActionsForButtonUp:", 3]); t += 0.1; } return a; };
const lock = n => { const a = []; let t = 0; for (let i = 1; i <= n; i++) { a.push([t, LOCK, "buttonDown:", 1], [t + 0.05, LOCK, "buttonDown:", 3], [t + 0.06, LOCK, ["", "singlePress:", "doublePress:", "triplePress:"][i], 3]); t += 0.14; } return a; };
const MOVES = { cameraPress: taps(CAM, 1), cameraDouble: taps(CAM, 2), cameraTriple: taps(CAM, 3), cameraHold: taps(CAM, 1, 0.9), actionPress: act(1), actionDouble: act(2), actionTriple: act(3), actionHold: act(1, true), lockPress: lock(1), lockDouble: lock(2), lockTriple: lock(3), lockHold: [[0, LOCK, "buttonDown:", 1], [0.4, LOCK, "longPress:", 1], [0.5, LOCK, "longPress:", 3], [0.5, LOCK, "buttonDown:", 3]],
  lockVolumeUp: [[0, "SBCombinationHardwareButtonActions", "performTakeScreenshotAction", 0]], volumeUp: taps(UP, 1), volumeUpHold: taps(UP, 1, 0.9), volumeDown: taps(DOWN, 1), volumeDownHold: taps(DOWN, 1, 0.9), volumeUpDown: [...taps(UP, 1), ...taps(DOWN, 1, 0.06, 0.1, 0.18)], volumeDownUp: [...taps(DOWN, 1), ...taps(UP, 1, 0.06, 0.1, 0.18)] };
const play = moves => {                                  // waits for the last press by SpringBoard's own clock, so a slow Mac does no harm
  const before = log().length, end = Math.max(...moves.map(m => m[0])) + 1.2; js("globalThis.done=0; after(" + end + ",()=>{done=1}); play(" + JSON.stringify(moves) + ")"); for (let i = 0; i < 60 && js("done") !== "1"; i++) nap(0.3); return log().slice(before).split("\n"); };
const fired = lines => lines.map(l => (l.match(/\[JS\] (\w+) -> /) || [])[1]).filter(Boolean).join(",");
js(`cls('SBLockScreenManager').sharedInstance().unlockUIFromSource_withOptions_(17,null)`); nap(2);
if (FIRST) {
set(Object.fromEntries(TRIGGERS.map(k => [k, "Do Nothing"])));
for (const [k, m] of Object.entries(MOVES)) { const f = fired(play(m)); check("only " + k, f === k, f); }
check("iOS got no part of a camera or volume press", !/capture|volume/.test(js("rigIOS()")));
set({}); for (const [k, want] of [["cameraDouble", 4], ["volumeUp", 2], ["actionPress", 2], ["lockPress", 3]]) { js("rigIOS()"); const f = fired(play(MOVES[k])), i = js("rigIOS()"); check("nothing assigned, all to iOS: " + k, f === "" && i.split(" ").length === want, i); }
set({ cameraPress: "Do Nothing" }); js("rigIOS()"); play([[0, ...CAM, 1, "pan"], [0.1, ...CAM, 3, "pan"]]); { const i = js("rigIOS()"); check("gestures of PullOver Pro pass", i.split(" ").length === 2, i); }

}
// ---- 3. what the actions do ----
const front = () => js("{const l=cls('SBApplicationController').sharedInstance().allInstalledApplications().filter(a=>{const p=a.processState(); return p&&p.isForeground()}).map(a=>String(a.bundleIdentifier())); l.join()||'home'}"), home = () => { js("APP().call('_simulateHomeButtonPressWithCompletion:',null)"); nap(2); };
const go = (action, target = "", key = "cameraPress", wait = 3) => { set({ [key]: action, [key + "Target"]: target }); const l = play(MOVES[key]); nap(wait); return l.filter(x => /\[JS|CRASH/.test(x)).map(x => x.replace(/^[\d.]+ /, "")).join(" ; "); };
if (PART === "effects") {
home(); go("Open App", "maps"); check("Open App by its name", front() === "com.apple.Maps", front()); shot("30-app-by-name");
home(); go("Open App", "com.apple.mobileslideshow", "cameraHold"); check("Open App by bundle id, held", front() === "com.apple.mobileslideshow", front());
{ const before = log().length; home(); go("Open App", "No Such App"); check("an unknown app does nothing", front() === "home" && log().slice(before).includes("no app named"), front()); }
go("Run Shortcut", "My Test & Gate", "actionDouble", 5); check("Run Shortcut opens Shortcuts", front() === "com.apple.shortcuts", front()); shot("31-shortcut"); home();
go("Open URL", "https://example.com", "volumeUpDown", 6); check("Open URL", front() === "com.apple.mobilesafari", front()); home();
js("rigPref('hiddenShortcuts', true)"); say("Shortcut in the background: " + go("Run Shortcut", "No Such Shortcut") + " | in front: " + front() + " | starts of SpringBoard: " + pid()); js("rigPref('hiddenShortcuts', false)"); home();
go("Open App", "maps"); { js("rigIOS()"); set({ cameraPress: "Do Nothing", volumeUp: "Do Nothing", keep: "com.apple.Maps" }); play([...MOVES.cameraPress, ...taps(UP, 1, 0.06, 0.1, 0.5)]); const i = js("rigIOS()"); check("an app that keeps its buttons", i.split(" ").length === 4, i); js("rigPref('keep','')"); }
home(); go("Control Center"); const cc = () => js("String(!!Number(APP().embeddedDisplayWindowScene().controlCenterController().isPresented()))"); check("Control Center opens", cc() === "true"); shot("32-control-center"); go("Control Center"); check("and closes", cc() === "false"); home();
go("App Switcher"); shot("33-switcher"); home(); go("Notification Center"); shot("34-notification-center"); home(); go("Spotlight"); shot("35-spotlight"); home();
const style = () => js("cls('UIScreen').mainScreen().traitCollection().userInterfaceStyle()"); { const a = style(); go("Toggle Dark Mode"); const b = style(); go("Toggle Dark Mode"); check("Dark Mode there and back", a !== b && style() === a, [a, b, style()].join()); }
go("Open App", "maps"); go("Open App", "photos"); go("Last App"); check("Last App", front() === "com.apple.Maps", front()); go("Quit Current App"); check("Quit Current App", front() === "home", front());

}
if (PART === "actions") {
// ---- 4. every action once; SpringBoard has to live ----
const results = [];
for (const a of ACTIONS.filter(a => !/^Lock$|Power Off|^Do Nothing$/.test(a)).concat("Power Off Slider", "Lock")) {
  const n = pid(), l = go(a, a === "Open App" ? "maps" : a === "Open URL" ? "https://example.com" : a === "Run Shortcut" ? "x" : "", "cameraPress", 1.5), alive = js("1+1") === "2" && pid() === n;
  results.push((alive ? "ok    " : "FAIL  ") + a + (/not available|failed|ERROR|no Camera|not a web/.test(l) ? "   here: " + l.replace(/\[JS\] cameraPress -> [^;]*;? ?/, "") : "")); if (!alive) { bad++; nap(25); start(); nap(1); }
  if (a !== "Lock") home();
}
say("every action, SpringBoard alive after it:\n  " + results.join("\n  "));
const isLocked = () => js("String(!!Number(cls('SBLockScreenManager').sharedInstance().isUILocked()))"); nap(1); check("Lock locks", isLocked() === "true"); shot("40-locked");
go("App Switcher"); shot("41-locked-no-switcher"); { const l = go("Camera"); say("Camera while locked: " + l + " | front " + front()); shot("42-locked-camera"); }

// ---- 5. off and on, speed ----
js("cls('SBLockScreenManager').sharedInstance().unlockUIFromSource_withOptions_(17,null)"); nap(2); set({ cameraPress: "Do Nothing" }); js("rigSwitch(false); rigIOS()"); { const f = fired(play(MOVES.cameraPress)), i = js("rigIOS()"); check("switched off: iOS has its button back", f === "" && i.split(" ").length === 2, i); } js("rigSwitch(true)"); check("on again", fired(play(MOVES.cameraPress)) === "cameraPress");
js("globalThis.st=rigStats()"); for (let i = 0; i < 10; i++) play(MOVES.cameraPress); say("hooks before and after ten presses: " + js("st") + " / " + js("rigStats()"));
check("no error in the log", !/JS ERROR|CRASH/.test(log()), (log().match(/.*(JS ERROR|CRASH).*/g) || []).slice(0, 4).join(" ; "));
}
say(bad ? bad + " failed" : "all passed"); process.exit(bad ? 1 : 0);
