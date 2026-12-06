import SwiftUI

/// Alternative emoji art from CDNs: Twemoji (jdecked), OpenMoji, Noto animated. "apple" = system font.
enum EmojiStyle {
  static func url(_ text: String, _ style: String) -> URL? {
    let sc = Array(text.unicodeScalars)
    guard style != "apple", let f = sc.first, f.value > 0x7F,
          sc.allSatisfy({ $0.properties.isEmoji || $0.value == 0x200D || $0.value == 0xFE0F || $0.value > 0x1F000 }) else { return nil }
    var hex = sc.map { String($0.value, radix: 16) }
    switch style {
    case "twemoji":
      if !hex.contains("200d") { hex.removeAll { $0 == "fe0f" } }
      return URL(string: "https://cdn.jsdelivr.net/gh/jdecked/twemoji@latest/assets/72x72/\(hex.joined(separator: "-")).png")
    case "openmoji":
      return URL(string: "https://cdn.jsdelivr.net/npm/openmoji@latest/color/72x72/\(hex.joined(separator: "-").uppercased()).png")
    case "noto":
      return URL(string: "https://fonts.gstatic.com/s/e/notoemoji/latest/\(hex.joined(separator: "_"))/512.gif")
    default: return nil }
  }
}

struct EmojiGlyph: View {
  let it: Item; let size: CGFloat
  @ObservedObject var store = Store.shared
  var body: some View {
    if let u = EmojiStyle.url(it.resolved, store.emojiStyle) {
      AsyncImage(url: u) { p in
        if let i = p.image { i.resizable().scaledToFit() }
        else if p.error != nil { Text(it.resolved).font(.system(size: size)) }
        else { Color.clear } }.frame(width: size, height: size)
    } else { Text(it.resolved).font(.system(size: size)).lineLimit(1).minimumScaleFactor(0.5) }
  }
}
