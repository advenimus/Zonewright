import AppKit
import Arranging
import DesktopKit
import Library
import SwiftUI
import ZoneModel

/// What the views of the panel show and ask for. What a press or a key means is decided by the
/// Arranger.
@MainActor
final class PanelModel {
  private unowned let controller: AppController
  var onClose: () -> Void = {}
  /// Opens the "..." menu.
  var onMenu: () -> Void = {}
  /// Where the "..." button is in the panel.
  var menuButton = CGRect.zero
  /// Where the pointer was when a key was pressed last.
  private var pointerAtLastKey: NSPoint?

  init(controller: AppController) {
    self.controller = controller
  }

  var arranger: Arranger { controller.arranger }
  var library: Library { arranger.library }
  var updates: AppUpdates? { controller.updates }
  var panel: MenuPanel? { arranger.panel }
  var display: Display? { arranger.panelDisplay }
  var hasAccess: Bool { arranger.access.map { $0 != .none } ?? false }

  var layoutInUse: ZoneModel.Layout? { display.map(arranger.layoutOutsideFullScreen) }

  var banner: PanelBanner? {
    arranger.panelBanner(
      pausesShortcuts: controller.shortcuts.board.hasPausedShortcuts,
      waitingUpdate: updates?.waitingVersion)
  }

  /// The keys that run an action from anywhere.
  func keys(of action: WindowAction) -> String? {
    controller.shortcuts.board.state(of: action.id).keys?.shortcut.description
  }

  // MARK: Pointing and pressing

  func point(at spot: PanelSpot, isInside: Bool) {
    // What scrolls by under a pointer at rest is not pointed at.
    guard NSEvent.mouseLocation != pointerAtLastKey else { return }
    if isInside { arranger.pointInPanel(at: spot) } else { arranger.stopPointingInPanel(at: spot) }
  }

  func press(_ spot: PanelSpot) {
    act(on: arranger.takeFromPanel(spot, under: banner))
  }

  func press(_ key: PanelKey) {
    pointerAtLastKey = NSEvent.mouseLocation
    act(on: arranger.pressInPanel(key, under: banner))
    if case .arrow = key, let spot = panel?.spot { say(PanelText.name(of: spot, in: self)) }
  }

  func run(_ command: Command) {
    act(on: arranger.runFromPanel(command))
  }

  private func act(on choice: PanelChoice?) {
    // Before anything else, so that no window opens under it.
    if panel == nil { onClose() }
    switch choice {
    case .run(let command, let window):
      controller.commands.perform(command, on: window, loggedAs: "panel")
    case .explain(let obstacle): say(PanelText.explanation(of: obstacle))
    case .fix(let banner): fix(banner)
    case .newLayout: leave { $0.offerNewLayout() }
    case .editLayouts: leave { $0.showLayouts() }
    case .settings: leave { $0.showSettings() }
    case .more: onMenu()
    case .quit: NSApp.terminate(nil)
    case nil: break
    }
  }

  private func fix(_ banner: PanelBanner) {
    switch banner {
    case .accessOff, .windowNotAllowed: leave { $0.showAccessWindow() }
    case .accessAsked: SystemSettingsPage.accessibility.open()
    case .libraryProblem, .lostLayout, .lostSpaceLayout: leave { $0.showLayouts() }
    case .tilingCompetes: leave { $0.showSettings(.snapping, at: .tiling) }
    case .shortcutsPaused: leave { $0.showSettings(.shortcuts, at: .defaultKeys) }
    case .updateWaiting: leave { $0.updates?.check() }
    }
  }

  // MARK: What opens a window

  /// Closes the panel first, and takes the front from the app that was used before it.
  func leave(_ open: (AppController) -> Void) {
    arranger.closePanel()
    onClose()
    NSApp.takeFront()
    open(controller)
  }

  func saveScene() {
    leave { controller in
      let suggestion = ScenesText.suggestedName(besides: controller.arranger.library.scenes)
      guard let name = SceneNamePrompt.ask(suggesting: suggestion) else { return }
      controller.commands.perform(.saveScene(name), loggedAs: "saveScene")
    }
  }

  // MARK: VoiceOver

  /// The panel opens over an app that stays in front, so VoiceOver is told of it.
  func sayOpened() {
    let news = banner.map { PanelText.title(of: $0, in: arranger) }
    let parts = ["Zonewright", news, PanelText.caption(in: self).text]
    say(parts.compactMap { $0 }.joined(separator: ". "))
  }

  private func say(_ text: String) {
    AccessibilityNotification.Announcement(text).post()
  }
}
