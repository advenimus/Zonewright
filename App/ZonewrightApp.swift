import AppIntents
import Arranging
import DesktopKit
import Library
import SwiftUI

@main
struct ZonewrightApp: App {
  @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

  /// The icon, its panel and the windows are made in AppKit, but an app must have a scene. This one
  /// never opens.
  var body: some Scene {
    Settings { EmptyView() }
      .commands {
        CommandGroup(replacing: .appInfo) {
          Button("About Zonewright") { delegate.controller.showSettings(.about) }
        }
        CommandGroup(replacing: .appSettings) {
          Button("Settings…") { delegate.controller.showSettings() }
            .keyboardShortcut(",")
        }
        // macOS gives an app with no window scene no key to close its windows.
        CommandGroup(replacing: .newItem) {
          Button("Close Window") { NSApp.keyWindow?.performClose(nil) }
            .keyboardShortcut("w")
        }
      }
  }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
  let controller = AppController(
    arranger: Arranger(
      desktop: MacDesktop(),
      library: Library(folder: Bundle.main.libraryFolder, device: Preferences().deviceID)))

  override init() {
    super.init()
    // What the Shortcuts actions work with. They can be what starts the app.
    let arranger = controller.arranger
    AppDependencyManager.shared.add(dependency: arranger)
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    controller.start()
  }

  /// A click on the Dock icon, or opening the app again, with no window to show.
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
    if !hasVisibleWindows { controller.showWindow() }
    return true
  }

  /// Files opened from Finder, and links opened in a browser or another app.
  func application(_ application: NSApplication, open urls: [URL]) {
    controller.open(urls)
  }
}
