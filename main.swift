import AppKit
import SpriteKit
import ServiceManagement

/// Where the Dock is. Exact if this app has Accessibility access, otherwise worked out from the Dock's own settings.
func dockRect(_ s: NSScreen) -> CGRect {
    let f = s.frame, v = s.visibleFrame, H = v.minY - f.minY
    guard H > 12 else { return CGRect(x: 0, y: 0, width: f.width, height: 0) }          // hidden or side Dock: snow sits on the screen edge
    if !CommandLine.arguments.contains("--guess"), AXIsProcessTrusted(), let d = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first {
        let app = AXUIElementCreateApplication(d.processIdentifier); var kids: CFTypeRef?; AXUIElementCopyAttributeValue(app, kAXChildrenAttribute as CFString, &kids)
        if let l = (kids as? [AXUIElement])?.first { var p: CFTypeRef?, z: CFTypeRef?; AXUIElementCopyAttributeValue(l, kAXPositionAttribute as CFString, &p); AXUIElementCopyAttributeValue(l, kAXSizeAttribute as CFString, &z)
            if let p, let z { var o = CGPoint.zero, q = CGSize.zero; AXValueGetValue(p as! AXValue, .cgPoint, &o); AXValueGetValue(z as! AXValue, .cgSize, &q); if q.width > 100 { return CGRect(x: o.x-f.minX-6, y: H-3, width: q.width+12, height: 0) } } }
    }
    let d = UserDefaults(suiteName: "com.apple.dock"), apps = d?.array(forKey: "persistent-apps") as? [[String: Any]] ?? [], others = d?.array(forKey: "persistent-others") ?? [], recent = (d?.object(forKey: "show-recents") as? Bool ?? true) ? (d?.array(forKey: "recent-apps") as? [[String: Any]] ?? []) : []
    func ids(_ a: [[String: Any]]) -> [String] { a.compactMap { ($0["tile-data"] as? [String: Any])?["bundle-identifier"] as? String } }
    let known = Set(ids(apps) + ids(recent) + ["com.apple.finder"]), extra = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular && !known.contains($0.bundleIdentifier ?? "") }.count
    let n = CGFloat(apps.count + others.count + recent.count + extra + 2), tile = CGFloat(d?.object(forKey: "tilesize") as? Double ?? 48), w = min(f.width-16, min(f.width-82, n*(tile+6) + 40) + CGFloat(Opt.d.integer(forKey: "dockExtra")))   // a full Dock shrinks its icons and stops about 41 points from each side
    return CGRect(x: (f.width-w)/2, y: H-3, width: w, height: 0)
}
func makeScene(_ s: NSScreen) -> Decor { Decor(size: s.frame.size, top: max(24, s.frame.maxY - s.visibleFrame.maxY), dock: { let d = dockRect(s); return CGRect(x: d.minX, y: d.minY, width: d.width, height: 0) }()) }

final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    var wins: [(NSWindow, SKView, Decor)] = [], item: NSStatusItem!, sig = ""
    func applicationDidFinishLaunching(_ n: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength); item.button?.title = "🎄"; let m = NSMenu(); m.delegate = self; item.menu = m; build()
        Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in self?.check() }
        let c = NSWorkspace.shared.notificationCenter
        for (k, p) in [(NSWorkspace.screensDidSleepNotification, true), (NSWorkspace.sessionDidResignActiveNotification, true), (NSWorkspace.screensDidWakeNotification, false), (NSWorkspace.sessionDidBecomeActiveNotification, false)] { c.addObserver(forName: k, object: nil, queue: .main) { [weak self] _ in self?.wins.forEach { $0.1.isPaused = p } } }
    }
    func signature() -> String { NSScreen.screens.map { "\($0.frame)\($0.visibleFrame)\(Int(dockRect($0).width/12))" }.joined() }
    func check() { let s = signature(); if s != sig { build() } }
    func build() {
        sig = signature(); wins.forEach { $0.0.orderOut(nil) }; wins = []; guard Opt.on("show") else { return }
        for s in NSScreen.screens {
            let w = NSWindow(contentRect: s.frame, styleMask: .borderless, backing: .buffered, defer: false); w.isOpaque = false; w.backgroundColor = .clear; w.hasShadow = false; w.ignoresMouseEvents = true; w.isReleasedWhenClosed = false
            w.level = Opt.on("front") ? .statusBar : NSWindow.Level(Int(CGWindowLevelForKey(.desktopIconWindow))+1); w.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
            let v = SKView(frame: CGRect(origin: .zero, size: s.frame.size)); v.allowsTransparency = true; v.ignoresSiblingOrder = true; v.preferredFramesPerSecond = 60; let d = makeScene(s); w.contentView = v; v.presentScene(d); w.setFrame(s.frame, display: true); w.orderFrontRegardless(); wins.append((w, v, d))
        }
    }
    // MARK: menu
    func menuNeedsUpdate(_ m: NSMenu) {
        m.removeAllItems()
        func add(_ t: String, _ a: Selector, _ on: Bool? = nil, _ rep: Any? = nil, to: NSMenu? = nil) { let i = NSMenuItem(title: t, action: a, keyEquivalent: ""); i.target = self; i.representedObject = rep; if let on { i.state = on ? .on : .off }; (to ?? m).addItem(i) }
        add("Decorations on", #selector(rebuildToggle), Opt.on("show"), "show"); m.addItem(.separator())
        for (t, k) in [("Falling snow", "snow"), ("String lights", "lights"), ("Snow on the Dock", "pile"), ("Christmas tree", "tree"), ("Santa", "santa")] { add(t, #selector(toggle), Opt.on(k), k) }
        func sub(_ t: String, _ names: [String], _ sel: Int, _ a: Selector) { let i = NSMenuItem(title: t, action: nil, keyEquivalent: ""), s = NSMenu(); for (k, n) in names.enumerated() { add(n, a, k == sel, k, to: s) }; i.submenu = s; m.addItem(i) }
        m.addItem(.separator()); sub("Snow amount", ["Light", "Normal", "Heavy"], Opt.amount, #selector(amount)); sub("Light colors", ["Change over time", "Ice", "Candy", "Classic", "Warm"], Opt.colors, #selector(colors))
        m.addItem(.separator()); add("Send Santa now", #selector(santa)); add("Clear the Dock now", #selector(clear))
        m.addItem(.separator()); if AXIsProcessTrusted() { let i = NSMenuItem(title: "Fitted to the Dock exactly", action: nil, keyEquivalent: ""); i.state = .on; m.addItem(i) } else { add("Fit to the Dock exactly…", #selector(trust)); add("Dock snow wider", #selector(dockW), nil, 40); add("Dock snow narrower", #selector(dockW), nil, -40) }
        m.addItem(.separator()); add("Show in front of windows", #selector(rebuildToggle), Opt.on("front"), "front"); add("Open at login", #selector(login), SMAppService.mainApp.status == .enabled); add("Quit", #selector(quit))
    }
    @objc func toggle(_ i: NSMenuItem) { let k = i.representedObject as! String; Opt.d.set(!Opt.on(k), forKey: k); wins.forEach { $0.2.apply() } }
    @objc func rebuildToggle(_ i: NSMenuItem) { let k = i.representedObject as! String; Opt.d.set(!Opt.on(k), forKey: k); build() }
    @objc func amount(_ i: NSMenuItem) { Opt.d.set(i.representedObject as! Int, forKey: "amount"); wins.forEach { $0.2.apply() } }
    @objc func colors(_ i: NSMenuItem) { Opt.d.set(i.representedObject as! Int, forKey: "colors") }
    @objc func trust() { _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary) }
    @objc func dockW(_ i: NSMenuItem) { Opt.d.set(Opt.d.integer(forKey: "dockExtra") + (i.representedObject as! Int), forKey: "dockExtra"); build() }
    @objc func santa() { wins.forEach { $0.2.callSanta() } }
    @objc func clear() { wins.forEach { $0.2.callPlough() } }
    @objc func login() { let s = SMAppService.mainApp; do { if s.status == .enabled { try s.unregister() } else { try s.register() } } catch { NSAlert(error: error).runModal() } }
    @objc func quit() { NSApp.terminate(nil) }
}
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
if let k = CommandLine.arguments.firstIndex(of: "--snapshot") {      // --snapshot folder t1,t2,...  : test pictures without showing anything
    let out = CommandLine.arguments[k+1], times = CommandLine.arguments[k+2].split(separator: ",").map { CGFloat(Double($0)!) }, s = NSScreen.main!
    print("screen", s.frame, "visible", s.visibleFrame, "dock", dockRect(s), "accessibility", AXIsProcessTrusted())
    let d = makeScene(s), v = SKView(frame: CGRect(origin: .zero, size: s.frame.size)); v.allowsTransparency = true
    for t in times { let a = Date(); var c = 0; while d.T < t { d.step(1/60); c += 1 }; print("t", t, "ms per frame", Date().timeIntervalSince(a)*1000/Double(max(1, c)), "bits", d.bits.count, "snow", d.h.max() ?? 0)
        if let i = v.texture(from: d, crop: CGRect(origin: .zero, size: d.size))?.cgImage() { try! NSBitmapImageRep(cgImage: i).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(out)/shot_\(Int(t*10)).png")) } else { print("no picture") } }
    exit(0)
}
let del = App(); app.delegate = del; app.run()
