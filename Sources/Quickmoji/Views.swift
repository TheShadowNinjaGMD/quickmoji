import SwiftUI

// MARK: - Liquid Glass (macOS 26+), material fallback before that
struct GlassPanel: ViewModifier {
  var radius: CGFloat
  @ViewBuilder func body(content: Content) -> some View {
    if #available(macOS 26, *) { content.glassEffect(.regular, in: .rect(cornerRadius: radius)) }
    else { content.background(.regularMaterial, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
      .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(.white.opacity(0.3), lineWidth: 0.5)) }
  }
}
extension View { func glass(_ r: CGFloat = 22) -> some View { modifier(GlassPanel(radius: r)) } }

// MARK: - Models
final class Suggest: ObservableObject {
  enum Style { case pill, grid, rows, mixed }
  @Published var items: [Item] = []
  @Published var sel = 0
  var style = Style.pill
  var onPick: (Int) -> Void = { _ in }
  var vstep: Int { style == .grid ? 3 : 1 }
  func move(_ d: Int) { guard !items.isEmpty else { return }; sel = max(0, min(items.count - 1, sel + d)) }
}
/// Arrow-key navigation shared by the floating boards.
final class Nav: ObservableObject {
  @Published var sel = 0
  var shown: [Item] = []; var gifs: [Gif] = []; var count = 0; var cols = 1
  var onPick: () -> Void = {}; var onClose: () -> Void = {}
  func move(_ d: Int) { guard count > 0 else { return }; sel = max(0, min(count - 1, sel + d)) }
  func handle(_ e: NSEvent) -> Bool {
    switch Int(e.keyCode) {
    case 123: move(-1)
    case 124: move(1)
    case 125: move(cols)
    case 126: move(-cols)
    case 36, 76, 48: onPick()
    case 53: onClose()
    default: return false
    }
    return true
  }
}

// MARK: - Inline suggestions (":" pill, "\" kaomoji grid, ";" GIF rows)
struct SuggestView: View {
  @ObservedObject var m: Suggest
  var body: some View {
    switch m.style {
    case .pill:
      HStack(spacing: 4) { ForEach(Array(m.items.enumerated()), id: \.element.id) { i, it in
        cell(i, EmojiGlyph(it: it, size: 28), fill: false) } }.padding(6).glass(40)
    case .grid:
      LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 3), spacing: 4) {
        ForEach(Array(m.items.enumerated()), id: \.element.id) { i, it in
          cell(i, Text(it.text).font(.system(size: 17)).lineLimit(1).minimumScaleFactor(0.5), fill: true) } }.padding(8).frame(width: 440).glass(28)
    case .mixed:   // ";" shows emoji matches on top, GIFs below
      VStack(alignment: .leading, spacing: 4) {
        HStack(spacing: 4) { ForEach(Array(m.items.enumerated()).filter { !$0.element.text.hasPrefix("http") }, id: \.element.id) { e in
          cell(e.offset, EmojiGlyph(it: e.element, size: 28), fill: false) } }
        ForEach(Array(m.items.enumerated()).filter { $0.element.text.hasPrefix("http") }, id: \.element.id) { e in
          GifRow(it: e.element).padding(.horizontal, 10).frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .background(e.offset == m.sel ? Color.primary.opacity(0.15) : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous)).contentShape(Rectangle()).onTapGesture { m.onPick(e.offset) } }
      }.padding(6).frame(width: 330).glass(26)
    case .rows:
      VStack(alignment: .leading, spacing: 2) { ForEach(Array(m.items.enumerated()), id: \.element.id) { i, it in
        GifRow(it: it).padding(.horizontal, 10).frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
          .background(i == m.sel ? Color.primary.opacity(0.15) : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous)).contentShape(Rectangle()).onTapGesture { m.onPick(i) } } }
        .padding(6).frame(width: 300).glass(20)
    }
  }
  func cell<V: View>(_ i: Int, _ v: V, fill: Bool) -> some View {
    v.frame(minWidth: 48, maxWidth: fill ? .infinity : 48, minHeight: 48)
      .background(i == m.sel ? Color.primary.opacity(0.15) : .clear, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
      .contentShape(Rectangle()).onTapGesture { m.onPick(i) }.onHover { if $0 { m.sel = i } }
  }
}

// MARK: - Emoji / kaomoji board (⌘⇧E, ⌘⇧K)
struct GridBoard: View {
  let items: [Item]; let cols: Int; let size: CGFloat; let cats: [(String, String)]; var withCustom = true
  @ObservedObject var nav: Nav; let onPick: (Item) -> Void
  @ObservedObject var store = Store.shared
  @State private var q = ""
  @State private var cat = "🕘"
  @FocusState private var focus: Bool

  var shown: [Item] {
    let base = (withCustom ? store.customItems : []) + items
    if !q.isEmpty { return Catalog.search(base, q, limit: 200) }
    switch cat {
    case "🕘": return Array((store.recents + base).prefix(200))
    case "⭐": return store.favItems
    default: return items.filter { $0.cat == cat } }
  }
  func sync() { nav.shown = shown; nav.count = shown.count; nav.sel = 0 }

  var body: some View {
    VStack(spacing: 0) {
      HStack { Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
        TextField("Search", text: $q).textFieldStyle(.plain).font(.title3.weight(.semibold)).focused($focus) }
        .padding(.horizontal, 12).padding(.vertical, 9).background(Color.primary.opacity(0.07), in: Capsule()).padding([.horizontal, .top], 12)
      ScrollViewReader { sp in
        ScrollView { LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: cols), spacing: 4) {
          ForEach(Array(shown.enumerated()), id: \.element.id) { i, it in
            EmojiGlyph(it: it, size: size).frame(maxWidth: .infinity, minHeight: size * 1.9)
              .background(i == nav.sel ? Color.primary.opacity(0.15) : .clear, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
              .id(i).help(it.title).accessibilityLabel(it.title).onTapGesture { onPick(it) }
              .contextMenu { Button(store.favs.contains(Store.key(it)) ? "Remove favourite" : "Add to favourites") { store.toggleFav(it) } }
          } }.padding(10) }
          .onChange(of: nav.sel) { sp.scrollTo(nav.sel, anchor: .center) }
      }
      HStack(spacing: 2) { ForEach([("clock", "🕘"), ("star", "⭐")] + cats, id: \.1) { c in
        Button { cat = c.1; q = "" } label: { Image(systemName: c.0).font(.system(size: 16)).frame(width: 36, height: 30)
          .background(cat == c.1 && q.isEmpty ? Color.primary.opacity(0.15) : .clear, in: Capsule()) }.buttonStyle(.plain) } }.padding(8)
    }
    .frame(width: cols == 3 ? 380 : 360, height: 470).glass(30)
    .onAppear { focus = true; sync() }
    .onChange(of: q) { sync() }.onChange(of: cat) { sync() }
  }
}

// MARK: - GIF board (⌘⇧G): two-column masonry, animated, starrable
struct AnimatedGif: NSViewRepresentable {
  let url: String; var onSize: ((CGSize) -> Void)? = nil
  static let cache = NSCache<NSString, NSImage>()
  func makeNSView(context: Context) -> NSImageView {
    let v = FitImageView(); v.animates = true; v.imageScaling = .scaleProportionallyUpOrDown
    v.setContentHuggingPriority(.defaultLow, for: .horizontal); v.setContentHuggingPriority(.defaultLow, for: .vertical); return v
  }
  func updateNSView(_ v: NSImageView, context: Context) {
    let report = onSize
    if let i = Self.cache.object(forKey: url as NSString) { v.image = i; DispatchQueue.main.async { report?(i.size) }; return }
    guard let u = URL(string: url) else { return }
    Task { if let d = try? await URLSession.shared.data(from: u).0, let i = NSImage(data: d) {
      Self.cache.setObject(i, forKey: url as NSString); await MainActor.run { v.image = i; report?(i.size) } } }
  }
}

struct GifBoard: View {
  @ObservedObject var nav: Nav; let onPick: (Gif) -> Void
  @ObservedObject var store = Store.shared
  @State private var q = ""
  @State private var sizes: [String: CGFloat] = [:]   // real width/height of each loaded GIF
  @State private var mode = 0   // 0 trending/search, 1 recent, 2 starred
  @State private var gifs: [Gif] = []
  @FocusState private var focus: Bool
  var list: [Gif] { mode == 2 ? store.starGifs(q) : mode == 1 ? store.recentGifList(q) : gifs }
  func sync() { nav.gifs = list; nav.count = list.count; nav.sel = 0 }

  var body: some View {
    VStack(spacing: 8) {
      HStack { HStack { Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
          TextField("Search GIFs", text: $q).textFieldStyle(.plain).font(.title3.weight(.semibold)).focused($focus) }
          .padding(.horizontal, 12).padding(.vertical, 9).background(Color.primary.opacity(0.07), in: Capsule())
        Picker("", selection: $mode) { Text("Trending").tag(0); Text("Recent").tag(1); Text("★").tag(2) }.pickerStyle(.segmented).labelsHidden().frame(width: 170) }.padding([.horizontal, .top], 12)
      if mode == 0 && !Gifs.hasKey { Text("Add a Giphy key in Settings > GIFs.").foregroundStyle(.secondary).frame(maxHeight: .infinity) }
      else { ScrollView { HStack(alignment: .top, spacing: 8) { column(0); column(1) }.padding(10) } }
    }
    .frame(width: 360, height: 540).glass(30)
    .onAppear { focus = true; sync() }
    .onChange(of: list.map(\.id)) { sync() }.onChange(of: mode) { sync() }
    .task(id: q) { guard (try? await Task.sleep(nanoseconds: 300_000_000)) != nil else { return }; gifs = await Gifs.search(q) }
  }
  func column(_ c: Int) -> some View {
    VStack(spacing: 8) { ForEach(Array(list.enumerated()).filter { $0.offset % 2 == c }, id: \.element.id) { item in tile(item.offset, item.element) } }
  }
  func tile(_ i: Int, _ g: Gif) -> some View {
    ZStack(alignment: .topTrailing) {
      AnimatedGif(url: g.preview, onSize: { sizes[g.id] = $0.width / max($0.height, 1) }).aspectRatio(sizes[g.id] ?? g.aspect, contentMode: .fit).allowsHitTesting(false)
      Image(systemName: store.isStarred(g) ? "star.fill" : "star").font(.system(size: 12)).foregroundStyle(.white).padding(7)
        .background(.black.opacity(0.35), in: Circle()).padding(6).onTapGesture { store.toggleStar(g) }
    }
    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.accentColor, lineWidth: i == nav.sel ? 3 : 0))
    .onTapGesture { onPick(g) }
  }
}

// MARK: - Floating panel (non-activating; boards also get arrow/return/esc handling)
final class FloatPanel: NSPanel {
  let wantsKey: Bool; var monitor: Any?
  init<V: View>(_ v: V, key: Bool) {
    wantsKey = key
    super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    level = .popUpMenu; isOpaque = false; backgroundColor = .clear; hasShadow = true
    collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    let h = NSHostingView(rootView: v); h.layer?.backgroundColor = .clear; contentView = h; setContentSize(h.fittingSize)
  }
  override var canBecomeKey: Bool { wantsKey }
  func attach(_ nav: Nav) {
    monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
      guard let self, self.isKeyWindow, nav.handle(e) else { return e }; return nil }
  }
  override func orderOut(_ sender: Any?) { if let m = monitor { NSEvent.removeMonitor(m); monitor = nil }; super.orderOut(sender) }
}

/// No intrinsic size, so SwiftUI decides the size and the GIF scales to fit inside it.
final class FitImageView: NSImageView {
  override var intrinsicContentSize: NSSize { NSSize(width: NSView.noIntrinsicMetric, height: NSView.noIntrinsicMetric) }
}

/// A GIF suggestion with a live thumbnail.
struct GifRow: View {
  let it: Item
  var body: some View {
    HStack(spacing: 10) {
      AnimatedGif(url: it.preview.isEmpty ? it.text : it.preview).frame(width: 44, height: 44).clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
      Text(it.name).lineLimit(1)
    }
  }
}
