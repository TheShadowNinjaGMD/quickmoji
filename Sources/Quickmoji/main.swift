import AppKit
import Carbon
import SwiftUI
import Sparkle

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
  let previewItem = NSMenuItem()
  var status: NSStatusItem!; let monitor = Monitor(); var picker: FloatPanel?; var target: NSRunningApplication?
  let updater = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
  var onboarding: NSWindow?; var settings: NSWindow?; var started = false

  func applicationDidFinishLaunching(_ n: Notification) {
    NSApp.setActivationPolicy(.accessory)
    URLCache.shared = URLCache(memoryCapacity: 64_000_000, diskCapacity: 400_000_000)   // GIFs load instantly the second time
    status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength); status.button?.image = NSImage(systemSymbolName: "face.smiling", accessibilityDescription: "Quickmoji")
    let m = NSMenu(); m.delegate = self
    previewItem.view = previewView(); m.addItem(previewItem); m.addItem(.separator())
    for (t, a) in [("Emoji  ⌘⇧E", #selector(openEmoji)), ("Kaomoji  ⌘⇧K", #selector(openKaomoji)), ("GIFs  ⌘⇧G", #selector(openGifs)),
                   ("Settings…", #selector(openSettings)), ("Permissions…", #selector(showOnboarding))] { m.addItem(withTitle: t, action: a, keyEquivalent: "").target = self }
    let up = m.addItem(withTitle: "Check for Updates…", action: #selector(SPUStandardUpdaterController.checkForUpdates(_:)), keyEquivalent: ""); up.target = updater
    m.addItem(.separator()); m.addItem(withTitle: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    status.menu = m
    hotkeys()
    if Perms.ok { startMonitor() } else { showOnboarding() }
  }
  func previewView() -> NSView { let h = NSHostingView(rootView: MenuGifList()); h.frame = NSRect(x: 0, y: 0, width: 300, height: 320); return h }
  func menuWillOpen(_ menu: NSMenu) { target = NSWorkspace.shared.frontmostApplication; previewItem.view = previewView() }   // fresh list each time
  func menuPick(_ g: Gif) { status.menu?.cancelTracking(); pickGif(g, cmd: false) }
  func glassWindow<V: View>(_ v: V, title: String) -> NSWindow {
    let w = NSWindow(contentViewController: NSHostingController(rootView: v))
    w.title = title; w.styleMask = [.titled, .closable, .fullSizeContentView]; w.titlebarAppearsTransparent = true
    w.isOpaque = false; w.backgroundColor = .clear; w.isMovableByWindowBackground = true; return w
  }
  func startMonitor() { guard !started else { return }; monitor.start(); started = true }

  @objc func showOnboarding() {
    let v = OnboardingView(onGranted: { [weak self] in self?.startMonitor() }, onDone: { [weak self] in self?.onboarding?.close(); self?.onboarding = nil; self?.startMonitor() })
    let w = glassWindow(v, title: "Welcome to Quickmoji"); w.center(); w.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true); onboarding = w
  }

  func hotkeys() {
    var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    InstallEventHandler(GetApplicationEventTarget(), { _, e, _ in
      var id = EventHotKeyID()
      GetEventParameter(e, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
      DispatchQueue.main.async { let d = NSApp.delegate as? AppDelegate; switch id.id { case 1: d?.openEmoji(); case 2: d?.openKaomoji(); default: d?.openGifs() } }
      return noErr }, 1, &spec, nil, nil)
    var ref: EventHotKeyRef?
    for (key, id) in [(kVK_ANSI_E, 1), (kVK_ANSI_K, 2), (kVK_ANSI_G, 3)] {
      RegisterEventHotKey(UInt32(key), UInt32(cmdKey | shiftKey), EventHotKeyID(signature: 0x514D4F4A, id: UInt32(id)), GetApplicationEventTarget(), 0, &ref) }
  }

  @objc func openEmoji() { board(Catalog.emoji, cols: 6, size: 30, cats: [("face.smiling", "😀"), ("pawprint", "🐶"), ("fork.knife", "🍕"), ("car", "🚗"), ("lightbulb", "💡"), ("heart", "❤️")], custom: true) }
  @objc func openKaomoji() { board(Catalog.kaomoji, cols: 3, size: 17, cats: [("face.smiling", "😀"), ("heart", "❤️"), ("cloud.rain", "😢"), ("sparkles", "✨")], custom: false) }
  func board(_ items: [Item], cols: Int, size: CGFloat, cats: [(String, String)], custom: Bool) {
    target = NSWorkspace.shared.frontmostApplication; picker?.orderOut(nil)
    let nav = Nav(); nav.cols = cols
    nav.onPick = { [weak self, weak nav] in guard let nav, nav.shown.indices.contains(nav.sel) else { return }; self?.pick(nav.shown[nav.sel]) }
    nav.onClose = { [weak self] in self?.picker?.orderOut(nil) }
    let p = FloatPanel(GridBoard(items: items, cols: cols, size: size, cats: cats, withCustom: custom, nav: nav, onPick: { [weak self] in self?.pick($0) }), key: true)
    p.attach(nav); present(p)
  }
  @objc func openGifs() {
    target = NSWorkspace.shared.frontmostApplication; picker?.orderOut(nil)
    let nav = Nav(); nav.cols = 2
    nav.onPick = { [weak self, weak nav] in guard let nav, nav.gifs.indices.contains(nav.sel) else { return }; self?.pickGif(nav.gifs[nav.sel], cmd: NSEvent.modifierFlags.contains(.command)) }
    nav.onClose = { [weak self] in self?.picker?.orderOut(nil) }
    let p = FloatPanel(GifBoard(nav: nav, onPick: { [weak self] in self?.pickGif($0, cmd: NSEvent.modifierFlags.contains(.command)) }), key: true)
    p.attach(nav); present(p)
  }
  func present(_ p: FloatPanel) { p.center(); p.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true); picker = p }

  func pick(_ it: Item) {
    Store.shared.addRecent(it); picker?.orderOut(nil); target?.activate(options: [])
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { Paster.insertEmoji(it) }
  }
  /// Plain click = what this app last got (link by default). ⌘-click flips link/file for this app.
  func pickGif(_ g: Gif, cmd: Bool) {
    picker?.orderOut(nil); target?.activate(options: [])
    Store.shared.addRecentGif(g)
    let bid = target?.bundleIdentifier ?? "", saved = Store.shared.mode(bid)
    let mode = cmd ? (saved == "file" ? "link" : "file") : saved; Store.shared.setMode(mode, bid)
    Task {
      let data = mode == "file" ? try? await URLSession.shared.data(from: URL(string: g.link)!).0 : nil
      try? await Task.sleep(nanoseconds: 150_000_000)
      await MainActor.run { if let d = data { Paster.insertGif(d) } else { Paster.insert(g.link) } }
    }
  }

  @objc func openSettings() {
    if settings == nil { settings = glassWindow(SettingsView(onSetup: { [weak self] in self?.showOnboarding() }), title: "Quickmoji Settings") }
    settings?.center(); settings?.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
  }
}

let app = NSApplication.shared, delegate = AppDelegate()
app.delegate = delegate; app.run()
