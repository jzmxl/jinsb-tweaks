import XCTest

/// BadgeWords on the simulator's real Home Screen. What SpringBoard shows is asked through the stand-in (sim/shim.m).
final class WordTests: XCTestCase {
    let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    let rig = URL(fileURLWithPath: "/tmp/sbrig")
    func say(_ s: String) { let u = rig.appendingPathComponent("ui.txt"); let d = (s + "\n").data(using: .utf8)!
        if let h = try? FileHandle(forWritingTo: u) { h.seekToEndOfFile(); h.write(d); try? h.close() } else { try? d.write(to: u) } }
    func check(_ name: String, _ ok: Bool, _ detail: String = "") { say((ok ? "ok    " : "FAIL  ") + name + (detail.isEmpty ? "" : "   [" + detail + "]")); XCTAssert(ok, name + " " + detail) }
    @discardableResult func js(_ code: String) -> String {
        let out = rig.appendingPathComponent("out.txt"), tmp = rig.appendingPathComponent("cmd.tmp"), cmd = rig.appendingPathComponent("cmd.js")
        try? FileManager.default.removeItem(at: out); try? FileManager.default.removeItem(at: cmd)
        try! ("{" + code + "}").write(to: tmp, atomically: false, encoding: .utf8); try! FileManager.default.moveItem(at: tmp, to: cmd)
        for _ in 0..<150 { if let s = try? String(contentsOf: out, encoding: .utf8) { return s }; usleep(100_000) }
        return "NO ANSWER"
    }
    func shot(_ n: String) { try? XCUIScreen.main.screenshot().pngRepresentation.write(to: rig.appendingPathComponent("shots/\(n).png")) }
    func home() { XCUIDevice.shared.press(.home); sleep(2) }
    let ALL = "const all=views('SBIconView').filter(v=>/Root|Dock/.test(String(v.location())));"
    /// what is written under an icon now: our words, "=" for the name iOS drew, "" for nothing; and whether the red badge shows
    func under(_ id: String) -> String { js(ALL + "const v=all.find(v=>String(v.icon().uniqueIdentifier())==='\(id)'); if(!v) 'no view'; else { const h=v.labelView(), o=h&&h.viewWithTag_(741002), r=v.accessoryView(); (o&&!o.isHidden() ? o.text() : h&&h.subviews().some(s=>s.tag()!==741002&&!s.isHidden()) ? '=' : '')+'|'+(r&&!r.isHidden() ? 'red' : '-'); }") }
    func badge(_ id: String, _ n: String) { js("cls('SBIconController').sharedInstance().iconManager().iconModel().leafIconForIdentifier_('\(id)').setOverrideBadgeNumberOrString_(\(n))") }
    var places: String { js(ALL + "all.map(v=>v.icon().uniqueIdentifier()+v.frame().map(Math.round)).join(';')") }

    func test1_Words() {
        continueAfterFailure = true
        let A = "com.apple.", news = [("mobilecal", "2"), ("Preferences", "1"), ("reminders", "5"), ("news", "12"), ("Health", "1"), ("DocumentsApp", "128"), ("MobileSMS", "3"), ("Maps", "4")]
        // a real badge of a real app, set before the tweak is on
        let app = XCUIApplication(bundleIdentifier: "com.rig.badger"); app.launchEnvironment = ["BADGE": "3"]; app.launch(); sleep(2)
        let allow = sb.buttons["Allow"].firstMatch; if allow.waitForExistence(timeout: 8) { allow.tap() } else { say("no question about notifications") }; sleep(2); home(); home()
        for (id, n) in news { badge(A + id, n) }; sleep(1); shot("10-before"); let p0 = places
        say("start: " + js("rigStart()")); sleep(1); shot("11-pills")
        check("no icon moved", p0 == places)
        check("Calendar", under(A + "mobilecal") == "2 events|-", under(A + "mobilecal")); check("Reminders", under(A + "reminders") == "5 reminders|-", under(A + "reminders"))
        check("an app without a badge keeps its name", under(A + "Passbook") == "=|-", under(A + "Passbook")); check("dock keeps its badge", under(A + "MobileSMS") == "|red", under(A + "MobileSMS"))
        check("a real badge of an app", under("com.rig.badger") == "3 notifications|-", under("com.rig.badger"))
        say("colours: " + js(ALL + "all.filter(v=>v.labelView()&&v.labelView().viewWithTag_(741002)).map(v=>v.icon().displayName()+' '+v.labelView().viewWithTag_(741002).backgroundColor()+' '+v.labelView().viewWithTag_(741002).frame().map(x=>Math.round(x*10)/10)).join('\\n        ')"))

        // changes while it is on
        app.launchEnvironment = ["BADGE": "7"]; app.launch(); sleep(3); home(); check("the real badge changes", under("com.rig.badger") == "7 notifications|-", under("com.rig.badger")); sb.swipeLeft(); sleep(1); sb.swipeLeft(); sleep(2); shot("12-other-page")
        app.launchEnvironment = ["BADGE": "0"]; app.launch(); sleep(3); home(); home(); check("badge gone: the name is back", under("com.rig.badger") == "=|-", under("com.rig.badger"))
        badge(A + "mobilecal", "3"); sleep(1); check("a badge counts up", under(A + "mobilecal") == "3 events|-", under(A + "mobilecal"))
        badge(A + "mobilecal", "null"); sleep(1); check("read: Calendar again", under(A + "mobilecal") == "=|-", under(A + "mobilecal")); badge(A + "Passbook", "1"); sleep(1); check("a first badge", under(A + "Passbook") == "1 notification|-", under(A + "Passbook")); badge(A + "mobilecal", "2")

        // opening an app, edit mode, a folder, lock
        let icon = sb.icons.matching(NSPredicate(format: "label BEGINSWITH 'Settings'")).firstMatch; if icon.exists { icon.tap(); sleep(2); shot("20-app-open"); home(); check("back from an app", under(A + "Preferences") == "1 alert|-", under(A + "Preferences")) } else { say("no Settings icon") }
        sb.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)).press(forDuration: 2); sleep(1); shot("21-edit-mode"); home(); home(); check("after edit mode", under(A + "reminders") == "5 reminders|-", under(A + "reminders"))
        let inside = js("const f=views('SBIconView').map(v=>v.icon()).find(i=>i&&i.isFolderIcon()&&String(i.displayName())==='Utilities'); const x=f.folder().lists()[0].icons()[0]; x.setOverrideBadgeNumberOrString_(2); x.uniqueIdentifier()"); sleep(1)
        say("folder: " + js(ALL + "const v=all.find(v=>v.icon().isFolderIcon()); const o=v.labelView().viewWithTag_(741002); v.icon().badgeNumberOrString()+' '+(o&&!o.isHidden()?o.text():'name')") + " (badge in \(inside))"); shot("22-folder-closed")
        let folder = sb.icons.matching(NSPredicate(format: "label BEGINSWITH 'Utilities'")).firstMatch; if folder.exists { folder.tap(); sleep(2); shot("23-folder-open"); home() }
        XCUIDevice.shared.perform(NSSelectorFromString("pressLockButton")); sleep(2); home(); sb.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.96)).press(forDuration: 0.05, thenDragTo: sb.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))); sleep(2); home(); check("after locking", under(A + "reminders") == "5 reminders|-", under(A + "reminders"))
        for _ in 0..<4 { sb.swipeLeft(); usleep(700_000) }; shot("24-app-library"); home(); home()
        say("time spent in hooks: " + js("rigStats()"))

        // the settings
        js("rigPref('dock', true)"); sleep(1); shot("30-dock-words"); check("words in the dock", under(A + "MobileSMS") == "3 texts|-", under(A + "MobileSMS")); js("rigPref('dock', false)"); sleep(1); check("dock badge back", under(A + "MobileSMS") == "|red", under(A + "MobileSMS")); shot("31-dock-off"); check("no icon moved by the dock setting", p0 == places)
        for (k, s) in ["Coloured text", "Plain text"].enumerated() { js("rigPref('style','\(s)')"); sleep(1); shot("32-look-\(k)") }; js("rigPref('style','Pill')")
        js("rigPref('quiet', true)"); sleep(1); shot("33-quiet"); check("quiet: no name without news", under(A + "mobileslideshow") == "|-", under(A + "mobileslideshow")); js("rigPref('quiet', false)"); sleep(1); check("names back", under(A + "mobileslideshow") == "=|-", under(A + "mobileslideshow"))
        js("rigPref('colour','Red')"); js("rigPref('own','Reminders = {n} to do; News = story')"); js("rigPref('capital', true)"); sleep(1); shot("34-own-words"); check("own words", under(A + "news") == "12 Stories|-", under(A + "news")); check("own text", under(A + "reminders") == "5 To do|-", under(A + "reminders"))
        js("rigPref('colour','Match the icon')"); js("rigPref('own','')"); js("rigPref('capital', false)")

        js("rigSwitch(false)"); sleep(1); shot("40-off"); check("switched off: name and red badge", under(A + "reminders") == "=|red", under(A + "reminders")); js("rigSwitch(true)"); sleep(1); check("on again", under(A + "reminders") == "5 reminders|-", under(A + "reminders"))
        js("rigDie()"); sleep(1); shot("41-jinsb-closed"); check("jinsb closed: name and red badge", under(A + "reminders") == "=|red", under(A + "reminders")); check("every icon where it was", p0 == places)
        js("rigStart()"); sleep(1); check("jinsb opened again", under(A + "reminders") == "5 reminders|-", under(A + "reminders"))
        say("log errors: " + ((try? String(contentsOf: rig.appendingPathComponent("log.txt"), encoding: .utf8))?.components(separatedBy: "\n").filter { $0.contains("ERROR") || $0.contains("CRASH") || $0.contains("no colour") || $0.contains("not exist") || $0.contains("SHIM") }.prefix(15).joined(separator: "\n") ?? "none"))
    }
}
