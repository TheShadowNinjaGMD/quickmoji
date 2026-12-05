import SwiftUI

/// Fills its zone with the GIF, scaled to fit (never overflows), with padding.
struct GifPreview: View {
  let url: String?; var pad: CGFloat = 10
  var body: some View {
    ZStack { if let u = url { AnimatedGif(url: u).padding(pad) } else { ProgressView() } }
      .frame(maxWidth: .infinity, maxHeight: .infinity).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
  }
}
/// Menu bar menu: a scrollable list of GIF options with live thumbnails. Click one to send it to the app you were in.
struct MenuGifList: View {
  @State private var gifs: [Gif] = []
  @State private var hover: String?
  var body: some View {
    ScrollView {
      LazyVStack(spacing: 4) {
        ForEach(gifs) { g in
          HStack(spacing: 10) {
            AnimatedGif(url: g.preview).frame(width: 52, height: 52).clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            Text(g.title).font(.callout).lineLimit(2); Spacer()
          }
          .padding(6).contentShape(Rectangle())
          .background(hover == g.id ? Color.primary.opacity(0.12) : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
          .onHover { hover = $0 ? g.id : nil }
          .onTapGesture { (NSApp.delegate as? AppDelegate)?.menuPick(g) }
        }
      }.padding(8)
    }
    .frame(width: 300, height: 320)
    .overlay { if gifs.isEmpty { ProgressView() } }
    .task { gifs = await Gifs.search("") }
  }
}
