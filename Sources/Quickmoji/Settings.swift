import SwiftUI
import ServiceManagement
import UniformTypeIdentifiers
struct SettingsView: View {
  @ObservedObject var s = Store.shared
  @ObservedObject var gh = GitHubLimiter.shared
  @State private var tab = 0
  @State private var login = SMAppService.mainApp.status == .enabled
  @State private var preview: String?
  var onSetup: () -> Void = {}
  let tabs = [("Customize", "slider.horizontal.3"), ("GIFs", "photo.on.rectangle"), ("Starred", "star"), ("General", "gearshape")]
  var body: some View {
    HStack(spacing: 12) {
      VStack(spacing: 6) {
        ForEach(tabs.indices, id: \.self) { i in
          Button { tab = i } label: { Label(tabs[i].0, systemImage: tabs[i].1).frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12).padding(.vertical, 9)
            .background(tab == i ? Color.primary.opacity(0.14) : .clear, in: RoundedRectangle(cornerRadius: 14, style: .continuous)) }.buttonStyle(.plain) }
        Spacer()
      }.padding(10).frame(width: 190).glass(26)
      Group { switch tab { case 0: CustomizeView(); case 1: gifs; case 2: starred; default: general } }
        .frame(maxWidth: .infinity, maxHeight: .infinity).glass(26)
    }.padding(14).padding(.top, 14).frame(width: 940, height: 620).background(.ultraThinMaterial)
  }
  var gifs: some View {
    VStack(alignment: .leading, spacing: 14) {
      Text("GIFs").font(.title2.bold())
      SecureField("Giphy API key (free at developers.giphy.com)", text: $s.giphyKey).textFieldStyle(.roundedBorder)
      Text("Also included, no key needed: github.com/snipe/animated-gifs").font(.caption).foregroundStyle(.secondary)
      VStack(alignment: .leading, spacing: 4) {
        Text(gh.cap == 0 ? "GitHub API: off (the startup check failed, so it is never used)" : "GitHub API: \(gh.used) of \(gh.cap) requests used this hour (limit is 10 under GitHub's)").font(.caption)
        if gh.cap > 0 { ProgressView(value: Double(gh.used), total: Double(gh.cap)) }
      }
      GifPreview(url: preview).frame(maxHeight: .infinity).glass(22)
      Button("Shuffle preview") { Task { preview = await Gifs.search("").randomElement()?.preview } }
    }.padding(22).task { preview = await Gifs.search("").randomElement()?.preview }
  }
  var starred: some View {
    VStack(alignment: .leading, spacing: 10) {
      Text("Starred GIFs").font(.title2.bold())
      if s.stars.isEmpty { Text("Star a GIF in the GIF board and it shows up here.").foregroundStyle(.secondary) }
      ScrollView { VStack(spacing: 8) { ForEach(s.stars.indices, id: \.self) { i in
        HStack { Text(s.stars[i][3]).lineLimit(1); Spacer()
          TextField("keywords", text: Binding(get: { s.stars[i][4] }, set: { s.stars[i][4] = $0 })).textFieldStyle(.roundedBorder).frame(width: 190)
          Button { s.stars.remove(at: i) } label: { Image(systemName: "trash") }.buttonStyle(.plain) }
          .padding(10).glass(14) } } }
    }.padding(22)
  }
  var general: some View {
    VStack(alignment: .leading, spacing: 16) {
      Text("General").font(.title2.bold())
      Picker("; trigger", selection: $s.semi) { Text("Emoji and GIFs").tag("both"); Text("Emoji only").tag("emoji"); Text("GIFs only").tag("gifs") }
      Picker("Emoji style", selection: $s.emojiStyle) { Text("Apple (system)").tag("apple"); Text("Twemoji").tag("twemoji"); Text("OpenMoji").tag("openmoji"); Text("Noto animated").tag("noto") }
      Text("Non-Apple styles paste as pictures (Noto as animated GIFs), so the app must accept images.").font(.caption).foregroundStyle(.secondary)
      Picker("Paste GIFs as", selection: $s.gifAs) { Text("The GIF itself").tag("file"); Text("A link").tag("link") }
      Text("⌘-click a GIF to do the opposite for that one.").font(.caption).foregroundStyle(.secondary)
      Picker("Skin tone", selection: $s.skin) { Text("Default").tag(-1); Text("Light").tag(0); Text("Medium-light").tag(1); Text("Medium").tag(2); Text("Medium-dark").tag(3); Text("Dark").tag(4) }
      HStack { Button("Export settings…") { exportSettings() }; Button("Import settings…") { importSettings() } }
      Toggle("Open at login", isOn: Binding(get: { login }, set: { on in login = on; try? (on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()) }))
      Button("Show permissions walkthrough…", action: onSetup)
      Spacer()
    }.padding(22)
  }
}

extension SettingsView {
  func exportSettings() { let p = NSSavePanel(); p.nameFieldStringValue = "quickmoji-settings.json"; if p.runModal() == .OK, let u = p.url { try? s.exportData().write(to: u) } }
  func importSettings() { let p = NSOpenPanel(); p.allowedContentTypes = [.json]; if p.runModal() == .OK, let u = p.url, let d = try? Data(contentsOf: u) { s.importData(d) } }
}
