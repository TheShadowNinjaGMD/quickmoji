import AppKit
/// Watches typing system-wide, shows suggestions for ":name" / "~name", and swallows Tab/Return/arrows while open.
final class Monitor {
  static let excluded: Set<String> = ["com.apple.Terminal", "com.googlecode.iterm2", "dev.warp.Warp-Stable", "com.mitchellh.ghostty"]
  let model = Suggest(); var buf = ""; var token = ""; var tap: CFMachPort?; var gifTask: Task<Void, Never>?
  lazy var panel = FloatPanel(SuggestView(m: model), key: false)

  func start() {
    model.onPick = { [weak self] i in self?.model.sel = i; self?.accept() }   // mouse click on a suggestion
    let cb: CGEventTapCallBack = { _, type, e, ref in
      let me = Unmanaged<Monitor>.fromOpaque(ref!).takeUnretainedValue()
      if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput { if let t = me.tap { CGEvent.tapEnable(tap: t, enable: true) }; return Unmanaged.passUnretained(e) }
      return me.handle(e)
    }
    tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
      eventsOfInterest: CGEventMask((1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.leftMouseDown.rawValue)), callback: cb, userInfo: Unmanaged.passUnretained(self).toOpaque())
    guard let t = tap else { NSLog("Quickmoji: grant Accessibility and Input Monitoring, then relaunch."); return }
    CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, t, 0), .commonModes)
  }

  func handle(_ e: CGEvent) -> Unmanaged<CGEvent>? {
    let pass = Unmanaged.passUnretained(e)
    if e.getIntegerValueField(.eventSourceUserData) == Paster.mark { return pass }
    if Monitor.excluded.contains(NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "") { return pass }   // terminals: ":" is everywhere
    if e.type == .leftMouseDown {   // clicking elsewhere cancels; clicking the popup itself must not
      if !(panel.isVisible && panel.frame.contains(NSEvent.mouseLocation)) { reset() }
      return pass }
    let code = Int(e.getIntegerValueField(.keyboardEventKeycode))
    if e.flags.contains(.maskCommand) || e.flags.contains(.maskControl) { reset(); return pass }
    if !model.items.isEmpty {
      switch code {
      case 123: model.move(-1); return nil
      case 124: model.move(1); return nil
      case 125: model.move(model.vstep); return nil
      case 126: model.move(-model.vstep); return nil
      case 48, 36: accept(); return nil
      case 53: reset(); return nil
      default: break }
    }
    if code == 51 { if !buf.isEmpty { buf.removeLast() }; refresh(); return pass }
    if (123...126).contains(code) { reset(); return pass }
    var n = 0, u = [UniChar](repeating: 0, count: 4)
    e.keyboardGetUnicodeString(maxStringLength: 4, actualStringLength: &n, unicodeString: &u)
    let s = String(utf16CodeUnits: u, count: n)
    if s == ":", token.first == ":", let it = Catalog.exact(String(token.dropFirst()).lowercased()) {   // ":rocket:" inserts on the closing colon
      let k = token.count; reset(); Store.shared.addRecent(it); Paster.insertEmoji(it, deleting: k); return nil }
    if n == 0 || s.rangeOfCharacter(from: .whitespacesAndNewlines) != nil { reset(); return pass }
    buf += s; if buf.count > 40 { buf.removeFirst() }
    refresh(); return pass
  }

  func refresh() {
    gifTask?.cancel()
    guard let t = Trigger.parse(buf) else { return hide() }
    token = t; let kind = token.first!, q = String(token.dropFirst())
    if kind == ";" {
      let mode = Store.shared.semi
      let emo = mode == "gifs" ? [] : Catalog.search(Store.shared.customItems + Catalog.emoji, q, limit: 6)
      if mode == "emoji" { model.style = .pill; model.items = emo; model.sel = 0; if emo.isEmpty { hide() } else { place() }; return }
      if !emo.isEmpty { model.style = .pill; model.items = emo; model.sel = 0; place() }   // emoji appear instantly, GIFs join when loaded
      return gifSearch(q, emo)
    }
    let kao = kind == "\\"
    model.style = kao ? .grid : .pill
    model.items = Catalog.search(kao ? Catalog.kaomoji : Store.shared.customItems + Catalog.emoji, q, limit: kao ? 9 : 8); model.sel = 0
    model.items.isEmpty ? hide() : place()
  }
  func gifSearch(_ q: String, _ emo: [Item] = []) {
    let t = token
    gifTask = Task {
      try? await Task.sleep(nanoseconds: 300_000_000); guard !Task.isCancelled else { return }
      let g = await Gifs.search(q)
      await MainActor.run { guard self.token == t else { return }
        let ql = q.lowercased(); let st = Store.shared.stars.filter { $0[3].lowercased().contains(ql) || $0[4].lowercased().contains(ql) }.map { Item(text: $0[1], name: $0[3], preview: $0[2]) }
        let gi = Array((st + g.map { Item(text: $0.link, name: $0.title, preview: $0.preview) }).prefix(6)); self.model.style = gi.isEmpty ? .pill : (emo.isEmpty ? .rows : .mixed); self.model.items = emo + gi; self.model.sel = 0
        self.model.items.isEmpty ? self.hide() : self.place() }
    }
  }
  func place() {
    let p = caret() ?? NSEvent.mouseLocation
    panel.setContentSize(panel.contentView!.fittingSize)
    panel.setFrameTopLeftPoint(NSPoint(x: p.x, y: p.y - 6)); panel.orderFrontRegardless()
  }
  /// Text-cursor position via Accessibility (nil if the app doesn't expose it).
  func caret() -> NSPoint? {
    var f: CFTypeRef?, r: CFTypeRef?, b: CFTypeRef?
    guard AXUIElementCopyAttributeValue(AXUIElementCreateSystemWide(), kAXFocusedUIElementAttribute as CFString, &f) == .success,
          let el = f, AXUIElementCopyAttributeValue(el as! AXUIElement, kAXSelectedTextRangeAttribute as CFString, &r) == .success,
          let rng = r, AXUIElementCopyParameterizedAttributeValue(el as! AXUIElement, kAXBoundsForRangeParameterizedAttribute as CFString, rng, &b) == .success,
          let bv = b else { return nil }
    var rect = CGRect.zero; guard AXValueGetValue(bv as! AXValue, .cgRect, &rect), rect.height > 0 else { return nil }
    return NSPoint(x: rect.minX, y: NSScreen.screens[0].frame.height - rect.maxY)
  }
  func accept() {
    let it = model.items[model.sel], n = token.count; reset()
    guard it.text.hasPrefix("http") else { Store.shared.addRecent(it); return Paster.insertEmoji(it, deleting: n) }
    let bid = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""
    if Store.shared.mode(bid) == "file", let u = URL(string: it.text) {   // this app last got files: send the GIF itself
      for _ in 0..<n { Paster.key(51) }
      Task { if let d = try? await URLSession.shared.data(from: u).0 { await MainActor.run { Paster.insertGif(d) } } else { await MainActor.run { Paster.insert(it.text) } } }
    } else { Paster.insert(it.text, deleting: n) }
  }
  func hide() { model.items = []; panel.orderOut(nil) }
  func reset() { buf = ""; token = ""; hide() }
}
