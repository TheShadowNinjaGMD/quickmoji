import SwiftUI

/// Fills its zone with the GIF, scaled to fit (never overflows), with padding.
struct GifPreview: View {
  let url: String?; var pad: CGFloat = 10
  var body: some View {
    ZStack { if let u = url { AnimatedGif(url: u).padding(pad) } else { ProgressView() } }
      .frame(maxWidth: .infinity, maxHeight: .infinity).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
  }
}
/// Shown at the top of the menu bar menu.
struct MenuGifPreview: View {
  @State private var gif: Gif?
  var body: some View {
    VStack(spacing: 6) {
      GifPreview(url: gif?.preview).frame(width: 240, height: 170).glass(18)
      Text(gif?.title ?? "Loading…").font(.caption).foregroundStyle(.secondary).lineLimit(1)
    }.padding(10).frame(width: 260, height: 215)
     .task { gif = await Gifs.search("").randomElement() }
     .onTapGesture { (NSApp.delegate as? AppDelegate)?.openGifs() }
  }
}
