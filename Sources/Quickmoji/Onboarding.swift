import SwiftUI
import ApplicationServices

enum Perms {
  static var ax: Bool { AXIsProcessTrusted() }
  static var input: Bool { CGPreflightListenEventAccess() }
  static var ok: Bool { ax && input }
  static func askAX() { _ = AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary) }
  static func askInput() { _ = CGRequestListenEventAccess(); open("ListenEvent") }
  static func open(_ pane: String) { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_\(pane)")!) }
}

struct OnboardingView: View {
  let onGranted: () -> Void; let onDone: () -> Void
  @State private var ax = Perms.ax
  @State private var input = Perms.input
  @State private var test = ""
  @FocusState private var focus: Bool
  var ok: Bool { ax && input }
  var body: some View {
    VStack(spacing: 16) {
      Image(systemName: "face.smiling").font(.system(size: 40)).frame(width: 84, height: 84).glass(42)
      Text("Welcome to Quickmoji").font(.system(size: 28, weight: .bold))
      Text("Emoji, kaomoji and GIFs in every app. Two quick permissions and you're set.").multilineTextAlignment(.center).foregroundStyle(.secondary)
      VStack(alignment: .leading, spacing: 10) {
        Text("Why Quickmoji needs access").font(.headline)
        Label("Accessibility lets it type the emoji you pick into the app you're using, and find your text cursor so suggestions appear beside it.", systemImage: "hand.point.up.left")
        Label("Input Monitoring lets it notice when you type  :  \\  or  ;  so it can offer suggestions as you go.", systemImage: "keyboard")
        Label("Your keystrokes stay on your Mac. Only a GIF search word is sent to the GIF service.", systemImage: "lock")
      }.font(.callout).padding(16).frame(maxWidth: .infinity, alignment: .leading).glass(22)
      row("Accessibility", ax) { Perms.askAX() }
      row("Input Monitoring", input) { Perms.askInput() }
      VStack(alignment: .leading, spacing: 8) {
        Text("Try it").font(.headline)
        TextField(ok ? "Type :smile, \\happy or ;cat, then ← → and Tab" : "Unlocks once both permissions are allowed", text: $test)
          .textFieldStyle(.plain).font(.title3).focused($focus).disabled(!ok)
          .padding(.horizontal, 14).padding(.vertical, 10).background(Color.primary.opacity(0.07), in: Capsule())
      }.padding(16).frame(maxWidth: .infinity, alignment: .leading).glass(22).opacity(ok ? 1 : 0.55)
      Button(action: onDone) { Text(ok ? "Start using Quickmoji" : "Waiting for permissions…").frame(maxWidth: .infinity) }
        .controlSize(.large).buttonStyle(.borderedProminent).disabled(!ok)
      Text("If suggestions don't appear after allowing, quit and reopen Quickmoji once.").font(.caption).foregroundStyle(.secondary)
    }
    .padding(28).frame(width: 520).background(.ultraThinMaterial)
    .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
      ax = Perms.ax; input = Perms.input; if ax && input { onGranted(); focus = true } }
  }
  func row(_ name: String, _ ok: Bool, _ ask: @escaping () -> Void) -> some View {
    HStack { Image(systemName: ok ? "checkmark.circle.fill" : "circle").foregroundStyle(ok ? .green : .secondary); Text(name).fontWeight(.medium); Spacer()
      if !ok { Button("Allow", action: ask).buttonStyle(.borderedProminent) } }
      .padding(.horizontal, 16).padding(.vertical, 10).glass(18)
  }
}
