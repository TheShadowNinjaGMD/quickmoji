import Foundation
enum Trigger {
  /// The ":name", "\name" or ";name" being typed at the end of `buf`. Only matches at the start of a word,
  /// so URLs (https://), times (10:30) and a:b are ignored.
  static func parse(_ buf: String) -> String? {
    guard let r = buf.range(of: #"(^|[\s(\[{"'])[:\\;][A-Za-z+0-9_-]{2,}$"#, options: .regularExpression) else { return nil }
    var t = String(buf[r]); if let f = t.first, !":\\;".contains(f) { t.removeFirst() }
    return t
  }
}
