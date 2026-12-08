import AppKit
enum Paster {
  static let mark: Int64 = 0x514D
  /// Deletes `n` typed characters, then pastes `text` into the focused app and restores the clipboard.
  /// Replaces the last `n` characters before the caret through Accessibility: no fake keystrokes, clipboard untouched.
  /// Returns false when the app doesn't cooperate, so callers fall back to paste.
  static func axReplace(_ text: String, deleting n: Int) -> Bool {
    var f: CFTypeRef?, r: CFTypeRef?
    guard AXUIElementCopyAttributeValue(AXUIElementCreateSystemWide(), kAXFocusedUIElementAttribute as CFString, &f) == .success, let el = f,
          AXUIElementCopyAttributeValue(el as! AXUIElement, kAXSelectedTextRangeAttribute as CFString, &r) == .success, let rv = r else { return false }
    let ax = el as! AXUIElement; var range = CFRange()
    guard AXValueGetValue(rv as! AXValue, .cfRange, &range), range.location >= n else { return false }
    var nr = CFRange(location: range.location - n, length: n + range.length)
    guard let nv = AXValueCreate(.cfRange, &nr),
          AXUIElementSetAttributeValue(ax, kAXSelectedTextRangeAttribute as CFString, nv) == .success,
          AXUIElementSetAttributeValue(ax, kAXSelectedTextAttribute as CFString, text as CFString) == .success else { return false }
    var r2: CFTypeRef?; var after = CFRange()   // verify the caret now sits right after the inserted text
    guard AXUIElementCopyAttributeValue(ax, kAXSelectedTextRangeAttribute as CFString, &r2) == .success, let v2 = r2,
          AXValueGetValue(v2 as! AXValue, .cfRange, &after) else { return false }
    return after.length == 0 && after.location == nr.location + (text as NSString).length
  }
  static func insert(_ text: String, deleting n: Int = 0) {
    if axReplace(text, deleting: n) { return }
    let pb = NSPasteboard.general, old = pb.string(forType: .string)
    for _ in 0..<n { key(51) }
    pb.clearContents(); pb.setString(text, forType: .string)
    key(9, .maskCommand)
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { pb.clearContents(); if let o = old { pb.setString(o, forType: .string) } }
  }
  /// Honors the emoji style: system text, or an image (Twemoji/OpenMoji) / GIF (Noto animated) pasted into the app.
  static func insertEmoji(_ it: Item, deleting n: Int = 0) {
    guard let u = EmojiStyle.url(it.resolved, Store.shared.emojiStyle) else { return insert(it.resolved, deleting: n) }
    for _ in 0..<n { key(51) }
    let noto = Store.shared.emojiStyle == "noto"
    Task {
      if let d = try? await URLSession.shared.data(from: u).0, d.count > 100 {
        await MainActor.run { if noto { insertGif(d) } else { NSPasteboard.general.clearContents(); NSPasteboard.general.setData(d, forType: .png); key(9, .maskCommand) } }
      } else { await MainActor.run { insert(it.resolved) } }
    }
  }
  /// Pastes the GIF itself: a real file (so chat apps upload it) plus the raw GIF data (so image fields take it).
  static func insertGif(_ data: Data) {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("quickmoji", isDirectory: true)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let url = dir.appendingPathComponent("quickmoji-\(Int(Date().timeIntervalSince1970)).gif")
    try? data.write(to: url)
    let item = NSPasteboardItem()
    item.setData(data, forType: NSPasteboard.PasteboardType("com.compuserve.gif"))
    item.setString(url.absoluteString, forType: .fileURL)
    let pb = NSPasteboard.general; pb.clearContents(); pb.writeObjects([item])
    key(9, .maskCommand)
  }
  static func key(_ code: CGKeyCode, _ flags: CGEventFlags = []) {
    let src = CGEventSource(stateID: .combinedSessionState)
    for down in [true, false] {
      let e = CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: down)
      e?.flags = flags; e?.setIntegerValueField(.eventSourceUserData, value: mark); e?.post(tap: .cgSessionEventTap)
    }
  }
}
