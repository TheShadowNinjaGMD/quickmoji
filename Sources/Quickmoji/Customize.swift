import SwiftUI

/// Sidebar + grid + detail pane for managing keywords, like the system emoji viewer.
struct CustomizeView: View {
  @ObservedObject var store = Store.shared
  @State private var section = "all"
  @State private var q = ""
  @State private var selected: Item?
  @State private var newKw = ""
  let sections: [(String, String, String)] = [("all", "All Emoji", "square.grid.2x2"), ("recent", "Frequently Used", "clock"),
    ("😀", "Smileys & Emotion", "face.smiling"), ("🐶", "Animals & Nature", "pawprint"), ("🍕", "Food & Drink", "fork.knife"),
    ("🚗", "Travel & Places", "car"), ("💡", "Objects", "lightbulb"), ("❤️", "Symbols", "heart"), ("kao", "Kaomoji", "face.dashed")]

  var shown: [Item] {
    let base: [Item] = section == "kao" ? Catalog.kaomoji : Catalog.emoji
    if !q.isEmpty { return Catalog.search(base, q, limit: 400) }
    switch section {
    case "all", "kao": return base
    case "recent": return store.recents
    default: return base.filter { $0.cat == section } }
  }
  var body: some View {
    HStack(spacing: 0) {
      List(sections, id: \.0, selection: $section) { s in Label(s.1, systemImage: s.2).tag(s.0) }.listStyle(.sidebar).scrollContentBackground(.hidden).frame(width: 200)
      Divider()
      VStack(spacing: 0) {
        HStack { Image(systemName: "magnifyingglass").foregroundStyle(.secondary); TextField("Search", text: $q).textFieldStyle(.plain) }
          .padding(8).background(Color.primary.opacity(0.07), in: Capsule()).padding(12)
        ScrollView { LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: section == "kao" ? 3 : 9), spacing: 4) {
          ForEach(shown) { it in
            Text(it.text).font(.system(size: section == "kao" ? 15 : 28)).lineLimit(1).minimumScaleFactor(0.5).frame(maxWidth: .infinity, minHeight: 48)
              .background(selected?.id == it.id ? Color.accentColor.opacity(0.25) : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
              .onTapGesture { selected = it } } }.padding(.horizontal, 12) }
      }
      Divider()
      detail.frame(width: 250)
    }
  }
  @ViewBuilder var detail: some View {
    if let it = selected {
      let mine = store.custom.enumerated().filter { $0.element[1] == it.text }
      ScrollView { VStack(alignment: .leading, spacing: 12) {
        Text(it.text).font(.system(size: it.cat == "😀" && it.text.count > 3 ? 28 : 84)).minimumScaleFactor(0.4).frame(maxWidth: .infinity)
        Text(it.name.replacingOccurrences(of: "_", with: " ").capitalized).font(.title3.weight(.semibold)).frame(maxWidth: .infinity)
        Divider()
        Text("Custom keywords").font(.headline)
        ForEach(mine, id: \.offset) { m in HStack { Text(":" + m.element[0]); Spacer(); Button { store.custom.remove(at: m.offset) } label: { Image(systemName: "minus.circle") }.buttonStyle(.plain) } }
        HStack { TextField("Add keyword", text: $newKw).onSubmit { add(it) }
          Button { add(it) } label: { Image(systemName: "plus.circle.fill") }.buttonStyle(.plain) }
        Divider()
        Text("Default keywords").font(.headline)
        Text(it.name.split(whereSeparator: { $0 == "_" || $0 == " " }).joined(separator: "   ")).foregroundStyle(.secondary)
      }.padding(16) }
    } else { Text("Select an emoji to add your own keywords").foregroundStyle(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity) }
  }
  func add(_ it: Item) {
    let k = newKw.trimmingCharacters(in: .whitespaces).lowercased(); guard !k.isEmpty else { return }
    store.custom.append([k, it.text]); newKw = ""
  }
}
