import SwiftUI

/// Fills its zone with the GIF, scaled to fit (never overflows), with padding.
struct GifPreview: View {
  let url: String?; var pad: CGFloat = 10
  var body: some View {
    ZStack { if let u = url { AnimatedGif(url: u).padding(pad) } else { ProgressView() } }
      .frame(maxWidth: .infinity, maxHeight: .infinity).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
  }
}
