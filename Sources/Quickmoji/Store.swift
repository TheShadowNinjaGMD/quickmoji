import Foundation
/// Recents, custom keywords and the Giphy key, persisted in UserDefaults.
final class Store: ObservableObject {
  static let shared = Store(); private let d = UserDefaults.standard
  @Published var custom: [[String]] { didSet { d.set(custom, forKey: "custom") } }      // [keyword, text]
  @Published var emojiStyle: String { didSet { d.set(emojiStyle, forKey: "emojiStyle") } }
  @Published var skin: Int { didSet { d.set(skin, forKey: "skin") } }   // -1 default, 0...4 light to dark
  @Published var gifAs: String { didSet { d.set(gifAs, forKey: "gifAs") } }   // "file" (the GIF itself) | "link"
  @Published var semi: String { didSet { d.set(semi, forKey: "semi") } }   // "both" | "emoji" | "gifs"
  @Published var giphyKey: String { didSet { d.set(giphyKey, forKey: "giphyKey") } }
  @Published var favs: [String] { didSet { d.set(favs, forKey: "favs") } }
  @Published var stars: [[String]] { didSet { d.set(stars, forKey: "stars") } }   // [id, link, preview, title, keywords]
  static func key(_ it: Item) -> String { it.name + "\u{1F}" + it.text }
  static func parse(_ s: String) -> Item? { let p = s.components(separatedBy: "\u{1F}"); return p.count == 2 ? Item(text: p[1], name: p[0]) : nil }
  var favItems: [Item] { favs.compactMap(Store.parse) }
  func toggleFav(_ it: Item) { let k = Store.key(it); if favs.contains(k) { favs.removeAll { $0 == k } } else { favs.insert(k, at: 0) } }
  func isStarred(_ g: Gif) -> Bool { stars.contains { $0[0] == g.id } }
  func toggleStar(_ g: Gif) { if isStarred(g) { stars.removeAll { $0[0] == g.id } } else { stars.insert([g.id, g.link, g.preview, g.title, ""], at: 0) } }
  func starGifs(_ q: String) -> [Gif] {
    let q = q.lowercased()
    return stars.filter { q.isEmpty || $0[3].lowercased().contains(q) || $0[4].lowercased().contains(q) }
      .map { Gif(id: $0[0], title: $0[3], preview: $0[2], link: $0[1]) }
  }
  /// "link" or "file", remembered per app (bundle id).
  func mode(_ bid: String) -> String { gifAs }
  func setMode(_ m: String, _ bid: String) { var x = d.dictionary(forKey: "gifModes") as? [String: String] ?? [:]; x[bid] = m; d.set(x, forKey: "gifModes") }
  func addRecentGif(_ g: Gif) {
    var r = d.array(forKey: "recentGifs") as? [[String]] ?? []; r.removeAll { $0[0] == g.id }
    r.insert([g.id, g.link, g.preview, g.title], at: 0); d.set(Array(r.prefix(30)), forKey: "recentGifs")
  }
  func recentGifList(_ q: String) -> [Gif] {
    let r: [[String]] = d.array(forKey: "recentGifs") as? [[String]] ?? []
    let ql = q.lowercased()
    return r.filter { ql.isEmpty || $0[3].lowercased().contains(ql) }.map { Gif(id: $0[0], title: $0[3], preview: $0[2], link: $0[1]) }
  }
  func exportData() -> Data { (try? JSONSerialization.data(withJSONObject: ["custom": custom, "stars": stars, "favs": favs], options: .prettyPrinted)) ?? Data() }
  func importData(_ data: Data) {
    guard let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return }
    if let c = o["custom"] as? [[String]] { custom = c }; if let s = o["stars"] as? [[String]] { stars = s }; if let f = o["favs"] as? [String] { favs = f }
  }
  init() { favs = d.stringArray(forKey: "favs") ?? []; stars = d.array(forKey: "stars") as? [[String]] ?? []; custom = d.array(forKey: "custom") as? [[String]] ?? []; giphyKey = d.string(forKey: "giphyKey") ?? ""; emojiStyle = d.string(forKey: "emojiStyle") ?? "apple"; semi = d.string(forKey: "semi") ?? "both"; gifAs = d.string(forKey: "gifAs") ?? "file"; skin = d.object(forKey: "skin") as? Int ?? -1 }
  var customItems: [Item] { custom.map { Item(text: $0[1], name: $0[0].lowercased()) } }
  var recents: [Item] {
    (d.stringArray(forKey: "recents") ?? []).compactMap { s in
      let p = s.components(separatedBy: "\u{1F}"); return p.count == 2 ? Item(text: p[1], name: p[0]) : nil }
  }
  var uses: [String: Int] { d.dictionary(forKey: "uses") as? [String: Int] ?? [:] }
  func addRecent(_ it: Item) {
    var u = uses; u[it.text, default: 0] += 1; d.set(u, forKey: "uses")
    var r = d.stringArray(forKey: "recents") ?? []; let s = it.name + "\u{1F}" + it.text
    r.removeAll { $0 == s }; r.insert(s, at: 0); d.set(Array(r.prefix(30)), forKey: "recents")
  }
}
