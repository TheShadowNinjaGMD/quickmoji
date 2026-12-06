import Foundation
struct Item: Identifiable { let text: String; let name: String; var cat = ""; var codes: [String] = []; var skins: [String] = []; var preview = ""
  var title: String { codes.first ?? name }
  var resolved: String { let t = Store.shared.skin; return skins.indices.contains(t) ? skins[t] : text }
  var id: String { name + text } }
enum Catalog {
  static let aliases = ["thumbsup": "👍", "rocket": "🚀", "fire": "🔥", "joy": "😂", "heart": "❤️", "tada": "🎉",
    "eyes": "👀", "pray": "🙏", "100": "💯", "sob": "😭", "wave": "👋", "lgtm": "✅", "shrug": "🤷"]
  // Every emoji with a Unicode name, e.g. :grinning_face. Add your own keywords to `aliases`.
  static func cat(_ v: Int) -> String {
    switch v {
    case 0x1F600...0x1F64F, 0x1F910...0x1F93F, 0x1F970...0x1F97F, 0x1FAE0...0x1FAFF: return "😀"
    case 0x1F400...0x1F43F, 0x1F980...0x1F9AF, 0x1F330...0x1F335: return "🐶"
    case 0x1F345...0x1F37F, 0x1F950...0x1F96F: return "🍕"
    case 0x1F680...0x1F6FF, 0x1F300...0x1F32F: return "🚗"
    case 0x2600...0x27BF, 0x1F500...0x1F53F, 0x1F7E0...0x1F7FF: return "❤️"
    default: return "💡" }
  }
  static let generated: [Item] = {
    var out = aliases.map { Item(text: $0.value, name: $0.key, cat: cat(Int($0.value.unicodeScalars.first!.value))) }
    for r in [0x1F300...0x1FAFF, 0x2600...0x27BF] {
      for v in r {
        guard let s = Unicode.Scalar(v), s.properties.isEmojiPresentation, let n = s.properties.name else { continue }
        out.append(Item(text: String(s), name: n.lowercased().replacingOccurrences(of: " ", with: "_"), cat: cat(v)))
      }
    }
    return out
  }()
  static let kaomoji: [Item] = [
    ("happy joy cheer", "(≧▽≦)", "😀"), ("music dance", "♪┌(・o・)┘♪", "😀"), ("smile cute", "(◕‿◕)", "😀"), ("happy glad", "( ^ ▽ ^ )", "😀"),
    ("smile happy", "(^_^)", "😀"), ("sparkle excited", "☆*:.｡.o(≧▽≦)o.｡.:*☆", "✨"), ("cute blush", "(´｡• ᵕ •｡`)", "✨"),
    ("happy proud", "(⌒▽⌒)", "😀"), ("cheer yay", "ヽ(・∀・)ﾉ", "😀"), ("cute happy", "(o˘◡˘o)", "✨"), ("calm content", "( ˘︶˘ )", "😀"),
    ("sparkle magic", "(ﾉ´ヮ`)ﾉ*: ･ﾟ", "✨"), ("star eyes", "(★‿★)", "✨"), ("cute excited", "٩(◕‿◕｡)۶", "✨"), ("joy happy", "(*´▽`*)", "😀"),
    ("love heart", "(♥‿♥)", "❤️"), ("love hug", "(づ｡◕‿‿◕｡)づ", "❤️"), ("kiss love", "( ˘ ³˘)♥", "❤️"), ("blush shy", "(〃^▽^〃)", "❤️"),
    ("love cute", "(´♡‿♡`)", "❤️"), ("cat cute", "(=^･ω･^=)", "✨"), ("bear cute", "ʕ•ᴥ•ʔ", "✨"), ("shrug idk", "¯\\_(ツ)_/¯", "😢"),
    ("cry sad", "(╥﹏╥)", "😢"), ("sad down", "(︶︹︶)", "😢"), ("tableflip angry rage", "(╯°□°)╯︵ ┻━┻", "😢"), ("lenny", "( ͡° ͜ʖ ͡°)", "😀"),
    ("wink", "(^_~)", "😀"), ("sleepy tired", "(－.－)...zzz", "😢"), ("worried nervous", "(°ロ°)", "😢")
  ].map { Item(text: $0.1, name: $0.0, cat: $0.2) }
  static let emoji: [Item] = loadData() ?? generated
  /// Real keywords, shortcodes and skin tones from bundled emojibase data (falls back to Unicode names).
  static func loadData() -> [Item]? {
    guard let u = Bundle.main.url(forResource: "emoji", withExtension: "json"), let d = try? Data(contentsOf: u),
          let arr = (try? JSONSerialization.jsonObject(with: d)) as? [[String: Any]] else { return nil }
    var sc: [String: Any] = [:]
    if let su = Bundle.main.url(forResource: "shortcodes", withExtension: "json"), let sd = try? Data(contentsOf: su),
       let o = (try? JSONSerialization.jsonObject(with: sd)) as? [String: Any] { sc = o }
    func codes(_ h: String) -> [String] { if let s = sc[h] as? String { return [s] }; return sc[h] as? [String] ?? [] }
    let cats = [0: "😀", 1: "😀", 3: "🐶", 4: "🍕", 5: "🚗", 6: "🚗", 7: "💡", 8: "❤️", 9: "❤️"]
    var out: [Item] = aliases.map { Item(text: $0.value, name: $0.key, cat: "❤️", codes: [$0.key]) }
    for e in arr {
      guard let ch = e["emoji"] as? String, let label = e["label"] as? String, let g = e["group"] as? Int, let c = cats[g] else { continue }
      let cs = codes(e["hexcode"] as? String ?? ""), tags = e["tags"] as? [String] ?? []
      let name = (cs + [label.lowercased().replacingOccurrences(of: " ", with: "_")] + tags).joined(separator: " ")
      let skins = (e["skins"] as? [[String: Any]])?.compactMap { $0["emoji"] as? String } ?? []
      out.append(Item(text: ch, name: name, cat: c, codes: cs, skins: skins))
    }
    return out
  }
  static func exact(_ q: String) -> Item? { (Store.shared.customItems + emoji).first { $0.codes.contains(q) || $0.name == q } }
  static func search(_ items: [Item], _ q: String, limit: Int = 8) -> [Item] {
    let q = q.lowercased()
    if q.isEmpty { return Array(items.prefix(limit)) }
    func words(_ n: String) -> [Substring] { n.split(whereSeparator: { $0 == " " || $0 == "_" }) }
    let scored = items.compactMap { i -> (Int, Item)? in
      if i.name.hasPrefix(q) { return (0, i) }
      if words(i.name).contains(where: { $0.hasPrefix(q) }) { return (1, i) }
      return i.name.contains(q) ? (2, i) : nil }
    let uses = Store.shared.uses   // ties go to what you use most
    return Array(scored.sorted { ($0.0, -(uses[$0.1.text] ?? 0)) < ($1.0, -(uses[$1.1.text] ?? 0)) }.prefix(limit).map { $0.1 })
  }
}
