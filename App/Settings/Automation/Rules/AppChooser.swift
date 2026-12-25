import AppKit
import Library
import SwiftUI
import UniformTypeIdentifiers
import ZoneModel

/// Offers the apps that are running, and any other from the disk.
struct AppChooser: View {
  /// The apps that have been chosen already.
  let taken: Set<AppID>
  /// Gets nil for an app that no rule can be about, as it has no bundle identifier.
  let choose: (AppID?) -> Void

  init(besides taken: Set<AppID>, choose: @escaping (AppID?) -> Void) {
    self.taken = taken
    self.choose = choose
  }

  var body: some View {
    Menu(SettingRow.addAppRule.title) {
      Section("Running Now") {
        ForEach(running, id: \.app) { entry in
          Button {
            choose(entry.app)
          } label: {
            Image(nsImage: entry.app.icon)
            Text(entry.name)
          }
        }
      }
      Divider()
      Button("Other App…") { chooseFromDisk() }
    }
    .fixedSize()
  }

  private var running: [(app: AppID, name: String)] {
    var seen = taken
    return NSWorkspace.shared.runningApplications
      .filter { $0.activationPolicy == .regular && $0 != .current }
      .compactMap { running in
        running.bundleIdentifier.map { (AppID(rawValue: $0), running.localizedName ?? $0) }
      }
      .filter { seen.insert($0.0).inserted }
      .sorted { $0.1.localizedStandardCompare($1.1) == .orderedAscending }
      .map { (app: $0.0, name: $0.1) }
  }

  private func chooseFromDisk() {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [.application]
    panel.directoryURL = URL(filePath: "/Applications", directoryHint: .isDirectory)
    panel.prompt = "Add"
    panel.message = "Choose an app to make a rule for."
    guard panel.runModal() == .OK, let url = panel.url else { return }
    let app = Bundle(url: url)?.bundleIdentifier.map(AppID.init(rawValue:))
    if app.map(taken.contains) != true { choose(app) }
  }
}
