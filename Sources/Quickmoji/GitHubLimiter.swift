import Foundation

/// Caps our own use of the GitHub API at 10 requests per hour under what GitHub allows.
/// On first launch it asks GitHub (the /rate_limit call is free) what the limit is:
/// if that works the cap becomes limit - 10 and stays that way; if not, the cap is 0 and the API is never used.
@MainActor
final class GitHubLimiter: ObservableObject {
  static let shared = GitHubLimiter()
  @Published var cap: Int
  @Published var used = 0
  private var checked: Bool
  private var stamps: [Date]
  private let d = UserDefaults.standard

  init() {
    cap = d.integer(forKey: "ghCap"); checked = d.bool(forKey: "ghChecked")
    stamps = (d.array(forKey: "ghStamps") as? [Date]) ?? []
    prune()
  }
  func prune() { stamps = stamps.filter { $0.timeIntervalSinceNow > -3600 }; used = stamps.count }

  /// Runs once, ever. Does nothing on later launches, so the value never changes.
  func probe() async {
    guard !checked else { return }
    var limit: Int?
    if let u = URL(string: "https://api.github.com/rate_limit"),
       let (data, resp) = try? await URLSession.shared.data(from: u), (resp as? HTTPURLResponse)?.statusCode == 200,
       let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
       let res = o["resources"] as? [String: Any], let core = res["core"] as? [String: Any] { limit = core["limit"] as? Int }
    cap = limit.map { max($0 - 10, 0) } ?? 0
    checked = true; d.set(cap, forKey: "ghCap"); d.set(true, forKey: "ghChecked")
  }
  /// True (and counts it) if a GitHub API request is allowed right now.
  func allow() -> Bool {
    prune(); guard used < cap else { return false }
    stamps.append(Date()); used = stamps.count; d.set(stamps, forKey: "ghStamps"); return true
  }
}
