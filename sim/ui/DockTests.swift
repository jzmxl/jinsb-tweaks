import XCTest
import ObjectiveC

/// A finger on the simulator's real Home Screen. What SpringBoard thinks is asked through the stand-in (sim/shim.m).
final class DockTests: XCTestCase {
    let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    let rig = URL(fileURLWithPath: "/tmp/sbrig")

    /// The jiggling icons never come to rest, and XCTest would wait a minute for that before every touch.
    override class func setUp() {
        guard let c = NSClassFromString("XCUIApplicationProcess") else { return }
        let two: @convention(block) (AnyObject, Bool, Bool) -> Void = { _, _, _ in usleep(300_000) }, one: @convention(block) (AnyObject, Bool) -> Void = { _, _ in usleep(300_000) }
        if let m = class_getInstanceMethod(c, NSSelectorFromString("waitForQuiescenceIncludingAnimationsIdle:isPreEvent:")) { method_setImplementation(m, imp_implementationWithBlock(two)) }
        if let m = class_getInstanceMethod(c, NSSelectorFromString("waitForQuiescenceIncludingAnimationsIdle:")) { method_setImplementation(m, imp_implementationWithBlock(one)) }
    }
    func look() -> String { js(L + "'list ' + L.frame() + ' columns ' + L.layout().layoutConfiguration().numberOfPortraitColumns() + ' icons ' + L.model().numberOfIcons() + ' offset ' + S.contentOffset() + ' content ' + S.contentSize() + ' enabled ' + S.isScrollEnabled() + ' spacing ' + L.iconSpacing() + ' editing ' + L.isEditing() + ' views ' + L.subviews().slice(0,24).map(v => Math.round(v.frame()[0]) + (v.isHidden() ? 'h' : '') + (v.alpha() < 1 ? 'a' + v.alpha() : '')).join(' ')") }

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
    func num(_ code: String) -> Double { Double(js(code)) ?? .nan }
    func shot(_ n: String) { try? XCUIScreen.main.screenshot().pngRepresentation.write(to: rig.appendingPathComponent("shots/\(n).png")) }
    func home() { XCUIDevice.shared.press(.home); sleep(2) }
    func at(_ x: Double, _ y: Double) -> XCUICoordinate { sb.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)) }

    let L = "const L=views('SBDockIconListView')[0], S=L.superview();"
    var count: Double { num(L + "L.model().numberOfIcons()") }
    var offset: Double { num(L + "S.contentOffset()[0]") }
    var order: [String] { js(L + "L.model().icons().map(i=>i.uniqueIdentifier()).join(',')").components(separatedBy: ",") }
    var pitch: Double { num(L + "const a=L.centerForIconAtIndex_(0)[0], b=L.centerForIconAtIndex_(1)[0]; b-a") }
    /// where the nth dock icon is on the screen now
    func spot(_ i: Int) -> CGPoint { let p = js(L + "L.convertPoint_toView_(L.centerForIconAtIndex_(\(i)), null).join(',')").components(separatedBy: ",").compactMap(Double.init); return p.count == 2 ? CGPoint(x: p[0], y: p[1]) : .zero }
    func swipe(_ dx: Double, _ v: XCUIGestureVelocity = .default) { let y = spot(0).y; let x = dx < 0 ? 380.0 : 60.0; at(x, y).press(forDuration: 0.02, thenDragTo: at(x + dx, y), withVelocity: v, thenHoldForDuration: 0); sleep(2) }
    func moveIn(_ ids: [Int]) -> String { js("""
        const im = cls('SBIconController').sharedInstance().iconManager().iconModel(), root = im.rootFolder(), dock = views('SBDockIconListView')[0].model(); let r = [];
        for (const n of \(ids)) { const icon = im.leafIconForIdentifier_('com.rig.app' + String(n).padStart(2, '0')); if (!icon) { r.push(n + ' missing'); continue; }
          for (const l of root.lists()) if (l.directlyContainsIcon_(icon)) l.removeIcon_(icon); dock.addIcon_(icon); }
        r.join(' ') + ' now ' + dock.numberOfIcons()
        """) }
    func snapped() -> (Bool, String) { let o = offset, p = pitch, k = o / p; return (abs(k - k.rounded()) < 0.02, String(format: "offset %.1f = %.2f icons", o, k)) }

    /// App 19 on its page again, a folder in the dock taken apart
    func putBack19() {
            js("""
            const C=cls('SBIconController').sharedInstance(), I=C.iconManager().iconModel(), R=I.rootFolder(), K=views('SBDockIconListView')[0].model(), P=R.lists()[0], it=I.leafIconForIdentifier_('com.rig.app19');
            for (const i of K.icons()) if (String(i.uniqueIdentifier()).startsWith('folder')) { const inner=i.folder().lists()[0], n=K.icons().map(x=>String(x.uniqueIdentifier())).indexOf(String(i.uniqueIdentifier())); const both=inner.icons(); K.removeIcon_(i); both.forEach(x=>{inner.removeIcon_(x); if (String(x.uniqueIdentifier())!=='com.rig.app19') K.addIcon_(x);}); }
            for (const l of [K,...R.lists()]) if (l.directlyContainsIcon_(it)) l.removeIcon_(it); P.addIcon_(it); C.iconManager().setEditing_(false)
            """); sleep(2)
    }
    func drop19(_ k: Int, _ dx: Double) -> String {
        let c = spot(k), b = order, f = sb.icons["App 19"].firstMatch.frame
        at(f.midX, f.minY + 34).press(forDuration: 1.3, thenDragTo: at(c.x + dx, c.y), withVelocity: .slow, thenHoldForDuration: 1.0); sleep(3)
        let a = order, r = a.count == b.count + 1 ? "put in at \(a.firstIndex { !b.contains($0) } ?? -1)" : a.contains { $0.hasPrefix("folder") } ? "FOLDER" : "nothing"
        putBack19(); return r
    }

    /// A dock of four, one app dropped at different places: is it put in, does it make a folder, is it refused?
    func test0_Drops() {
        continueAfterFailure = true; home()
        if ProcessInfo.processInfo.environment["STOCK"] == nil { js("rigStart()") }; say("drops: " + moveIn([1, 2])); sleep(2)
        let names = ["App 19", "Calendar", "Health"], y = spot(0).y
        js("rigWatch(() => { const L=views('SBDockIconListView')[0], m=L.displayedModel()||L.model(), s=i=>String(i.uniqueIdentifier()).split('.').pop().slice(0,14); return 'model ' + L.model().icons().map(s).join(' ') + ' | shown ' + m.icons().map(s).join(' ') + ' | columns ' + L.layout().layoutConfiguration().numberOfPortraitColumns() + ' w ' + Math.round(L.frame()[2]) + ' at ' + L.subviews().map(v=>Math.round(v.frame()[0])).join(','); })")
        for (k, dx, hold) in [(0, 48.0, 1.0), (1, 48.0, 1.0), (2, 48.0, 1.0), (3, 45.0, 1.0), (0, -45.0, 1.0), (2, 48.0, 0.3), (2, 40.0, 1.0), (2, 56.0, 1.0), (2, 48.0, 2.5)] {
            let c = spot(k), name = names[0]; let b = order; let f = sb.icons[name].firstMatch.frame
            js("log('DROP \(k) \(dx) \(hold)')")
            at(f.midX, f.minY + 34).press(forDuration: 1.3, thenDragTo: at(c.x + dx, y), withVelocity: .slow, thenHoldForDuration: hold); sleep(3)
            let a = order; let what = a.count == b.count + 1 ? "put in at \(a.firstIndex { !b.contains($0) } ?? -1)" : a.contains { $0.hasPrefix("folder") } ? "FOLDER" : "nothing"
            say("drop at icon \(k) \(dx > 0 ? "+" : "")\(dx), held \(hold) s: \(what)"); shot("60-drop-\(k)-\(Int(dx))-\(hold)")
            putBack19()
        }
        js("rigWatch(null)")
    }

    func test1_Dock() {
        continueAfterFailure = true
        home(); shot("10-before"); sb.icons["Photos"].firstMatch.press(forDuration: 1.5); sleep(1); home(); home()
        // Apple's own dock first: three icons, the same drops between the second and the third
        say("stock dock: " + moveIn([14])); sleep(2); _ = drop19(1, 40)
        for dx in [36.0, 40, 44, 48, 52, 56, 60] { say("stock dock, drop at +\(dx): " + drop19(1, dx)) }
        js("const C=cls('SBIconController').sharedInstance(), I=C.iconManager().iconModel(), K=views('SBDockIconListView')[0].model(), i=I.leafIconForIdentifier_('com.rig.app14'); K.removeIcon_(i); I.rootFolder().lists()[1].addIcon_(i); 0"); sleep(2)
        let c0 = js("const L=views('SBDockIconListView')[0]; [0,1].map(i=>L.convertPoint_toView_(L.centerForIconAtIndex_(i), null).join(',')).join(' ')")
        say("start: " + js("rigStart()")); sleep(1)
        let c1 = js(L + "[0,1].map(i=>L.convertPoint_toView_(L.centerForIconAtIndex_(i), null).join(',')).join(' ')")
        check("icons stay exactly where they were", c0 == c1, c0 + " -> " + c1); shot("11-tweak-on")
        say("corners: " + js(L + "const H=S.superview(); [H._continuousCornerRadius(), H.layer().cornerRadius(), H.layer().maskedCorners(), H.respondsToSelector_('cornerConfiguration') ? H.cornerConfiguration() : 'none', S.gestureRecognizers()].map(String).join(' | ')"))

        say("room: " + js(L + "[L.allowsAddingIconCount_(1), L.allowsAddingIconCount_(30), L.isFull(), L.maximumIconCount(), L.model().maxNumberOfIcons()].map(String).join(' ')"))
        // drag apps in by hand: past four
        for name in ["Photos", "Reminders", "Wallet", "Settings", "News"] {
            for _ in 0..<2 {
                let before = count, icon = sb.icons[name].firstMatch; guard icon.exists else { say("no icon " + name); break }
                let k = Int(before), l = k < 4 ? spot(k - 1) : spot(2), dx = k < 4 ? 85.0 : 38.0; let f = icon.frame
                at(f.midX, f.minY + 30).press(forDuration: 1.3, thenDragTo: at(l.x + dx, l.y), withVelocity: .slow, thenHoldForDuration: 1.0); sleep(2)
                if count == before + 1 || !sb.icons[name].firstMatch.exists { break }
            }
            say("dragged \(name): now \(count)  \(order.joined(separator: " "))"); shot("12-by-hand-\(name)"); say("   " + look())
        }
        check("a fifth, sixth and seventh app go in by hand", count == 7, "\(count)"); check("with the normal spacing", abs(pitch - 96) < 1, "\(pitch)"); say("7: " + look())
        home(); home()
        for dx in [36.0, 40, 44, 48, 52, 56, 60] { say("EndlessDock, drop at +\(dx): " + drop19(1, dx)) }
        shot("14-by-hand-done"); swipe(-250); check("and the dock scrolls to them", offset > 90, "\(offset)"); shot("15-by-hand-swiped")

        say("filling: " + moveIn(Array(1...14))); sleep(2); shot("20-twenty")
        check("the dock holds 21 apps", count == 21, "\(count)")
        var at0 = offset; swipe(-250); var s = snapped(); check("swipe left scrolls", offset > at0 + 50, "\(at0) -> \(offset)"); check("it stops on an icon", s.0, s.1); shot("21-swiped")
        swipe(120, .slow); s = snapped(); check("slow swipe right stops on an icon", s.0, s.1)
        for _ in 0..<12 { swipe(-300, .fast) }
        let end = num(L + "S.contentSize()[0]-S.bounds()[2]"); check("the last app can be reached", abs(offset - end) < 1, "\(offset) of \(end)"); shot("22-end")
        let last = order.last ?? ""; let lp = spot(Int(count) - 1); at(lp.x, lp.y).tap(); sleep(3)
        check("tapping the last app opens it", XCUIApplication(bundleIdentifier: last).state == .runningForeground, last); shot("23-app-open")
        home(); check("the dock stays where it was", abs(offset - end) < 1, "\(offset)"); shot("24-back-home")

        // rearranging at the far end
        var before = order; let n = before.count, a = spot(n - 1), b = spot(n - 4)
        at(a.x, a.y).press(forDuration: 1.3, thenDragTo: at(b.x - 36, b.y), withVelocity: .slow, thenHoldForDuration: 1.0); sleep(2); shot("25-reordered")
        check("rearranging inside the scrolled dock", order.count == n && order != before && Set(order) == Set(before), order.suffix(5).joined(separator: " ")); home(); home()
        before = order; let o = spot(before.count - 2); at(o.x, o.y).press(forDuration: 1.3, thenDragTo: at(220, 480), withVelocity: .slow, thenHoldForDuration: 1.0); sleep(2); shot("26-dragged-out"); say("dragged out: " + look()); sleep(2); say("2 s later: " + look()); shot("26b-dragged-out")
        check("icons keep their distance after dragging one out", abs(pitch - 96) < 1, "\(pitch)")
        if abs(pitch - 96) >= 1 { for c in ["L.setIconSpacing_([0,0]); L.layoutIconsNow()", "L.setIconSpacing_([28.2,0]); L.layoutIconsNow()", "L.setLayoutProvider_(L.layoutProvider()); L.layoutIconsNow()"] { js(L + c); sleep(1); say("  after " + c + ": " + look()) } }
        check("dragging an app out", order.count == before.count - 1, "\(before.count) -> \(order.count)"); home(); home()
        let e2 = num(L + "S.contentSize()[0]-S.bounds()[2]"); check("no empty space at the end afterwards", offset <= e2 + 1, "\(offset) of \(e2)")

        js("rigPref('scroll','Full pages')"); for _ in 0..<12 { swipe(300, .fast) }; at0 = offset; check("back at the first app", abs(at0) < 1, "\(at0)")
        swipe(-250); let pg = offset / (pitch * 4); check("full pages stops on a page", abs(pg - pg.rounded()) < 0.02 && pg > 0.5, String(format: "page %.2f", pg)); shot("27-page")
        js("rigPref('scroll','Free')"); swipe(-130, .slow); say(String(format: "free scrolling stops at %.2f icons", offset / pitch))
        js("rigPref('scroll','Snap to icon')")

        for k in [5, 3, 4] { js("rigPref('shown',\(k))"); sleep(1); shot("30-shown-\(k)"); let q = snapped(); check("\(k) shown, still on an icon", q.0, q.1) }

        sb.swipeLeft(); sleep(2); shot("31-other-page"); check("Home Screen pages still turn", count > 0); home()
        XCUIDevice.shared.perform(NSSelectorFromString("pressLockButton")); sleep(2); home(); at(220, 900).press(forDuration: 0.05, thenDragTo: at(220, 200)); sleep(2); shot("32-after-lock")
        check("still there after locking", js(L + "S.tag()") == "741001")
        say("time spent in hooks: " + js("rigStats()"))

        let c = count; js("rigSwitch(false)"); sleep(1); shot("40-off"); check("switched off, no app lost", count == c, "\(count)")
        js("rigSwitch(true)"); sleep(5); shot("41-on-again"); say("written down: " + js("cls('NSUserDefaults').standardUserDefaults().arrayForKey_('com.jzmxl.endlessdock.icons')")); swipe(-250); check("on again, it scrolls", offset > 50, "\(offset)")
        js("rigDie()"); sleep(1); shot("42-jinsb-closed"); swipe(-250); shot("43-jinsb-closed-swipe"); say("after jinsb is closed: " + js(L + "[L.frame(), S.contentOffset(), L.layout().layoutConfiguration().numberOfPortraitColumns()].map(String).join(' | ')"))
        say("log errors: " + ((try? String(contentsOf: rig.appendingPathComponent("log.txt"), encoding: .utf8))?.components(separatedBy: "\n").filter { $0.contains("ERROR") || $0.contains("CRASH") }.prefix(12).joined(separator: "\n") ?? "none"))
    }
}
