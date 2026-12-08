import Foundation
struct Gif: Identifiable { let id: String; let title: String; let preview: String; let link: String; var aspect: CGFloat = 1 }

/// GIF sources: Giphy (needs a free key) and github.com/snipe/animated-gifs (no key). Results are interleaved.
enum Gifs {
  static let rawBase = "https://raw.githubusercontent.com/snipe/animated-gifs/master/"
  static var hasKey: Bool { true }   // the snipe source needs no key
  static func search(_ q: String) async -> [Gif] {
    async let a = giphy(q); async let b = classics(q)
    let x = await a, y = await b; var out: [Gif] = []
    for i in 0..<max(x.count, y.count) { if i < x.count { out.append(x[i]) }; if i < y.count { out.append(y[i]) } }
    return out
  }
  static func json(_ base: String, _ items: [String: String]) async -> [String: Any]? {
    var c = URLComponents(string: base)!; c.queryItems = items.map { URLQueryItem(name: $0.key, value: $0.value) }
    guard let (d, _) = try? await URLSession.shared.data(from: c.url!) else { return nil }
    return (try? JSONSerialization.jsonObject(with: d)) as? [String: Any]
  }
  static func giphy(_ q: String) async -> [Gif] {
    let k = Store.shared.giphyKey; guard !k.isEmpty else { return [] }
    let j = await json("https://api.giphy.com/v1/gifs/" + (q.isEmpty ? "trending" : "search"), ["api_key": k, "q": q, "limit": "20"])
    guard let arr = j?["data"] as? [[String: Any]] else { return [] }
    return arr.compactMap { g in
      guard let id = g["id"] as? String, let im = g["images"] as? [String: Any],
            let s = im["fixed_width_small"] as? [String: Any], let su = s["url"] as? String,
            let o = im["original"] as? [String: Any], let ou = o["url"] as? String else { return nil }
      let w = Double(s["width"] as? String ?? "") ?? 1, h = Double(s["height"] as? String ?? "") ?? 1
      return Gif(id: "g" + id, title: g["title"] as? String ?? "GIF", preview: su, link: ou, aspect: CGFloat(w / max(h, 1)))
    }
  }
  static var tree: [String]?
  /// Every .gif path in the repo. jsDelivr has no rate limit; the GitHub API is the fallback.
  static func loadTree() async -> [String] {
    if let u = URL(string: "https://data.jsdelivr.com/v1/package/gh/snipe/animated-gifs@master/flat"),
       let (d, _) = try? await URLSession.shared.data(from: u),
       let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any], let files = o["files"] as? [[String: Any]] {
      let paths = files.compactMap { $0["name"] as? String }.map { String($0.dropFirst()) }.filter { $0.lowercased().hasSuffix(".gif") }
      if !paths.isEmpty { return paths } }
    guard await GitHubLimiter.shared.allow() else { return [] }
    let j = await json("https://api.github.com/repos/snipe/animated-gifs/git/trees/master", ["recursive": "1"])
    let tree = j?["tree"] as? [[String: Any]] ?? []
    return tree.compactMap { $0["path"] as? String }.filter { $0.lowercased().hasSuffix(".gif") }
  }
  static func classics(_ q: String) async -> [Gif] {
    if tree == nil || tree!.isEmpty { tree = await loadTree() }
    let words = q.lowercased().split(separator: " ").map(String.init)
    let hits = (tree ?? []).filter { p in let l = p.lowercased(); return words.allSatisfy { l.contains($0) } }
    let pick = q.isEmpty ? Array(hits.shuffled().prefix(20)) : Array(hits.prefix(20))
    return pick.map { p in
      let u = rawBase + p.split(separator: "/").map { String($0).addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? String($0) }.joined(separator: "/")
      let name = (p.split(separator: "/").last.map(String.init) ?? p).replacingOccurrences(of: ".gif", with: "").replacingOccurrences(of: "-", with: " ")
      return Gif(id: "s" + p, title: name, preview: u, link: u) }
  }
}
