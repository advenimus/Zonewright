import AppKit
import Arranging
import Library
import SwiftUI
import ZoneModel

/// The one window, with the layouts and the settings. It is made when first asked for, and kept, so
/// that undo in the editor lasts while Zonewright runs.
@MainActor
final class MainWindow {
  private static let size = NSSize(width: 1140, height: 748)

  let navigation = WindowNavigation()
  private let arranger: Arranger
  private let shortcuts: ShortcutKeys
  private let tour: TourGuide
  private let sync: CloudSync?
  private let updates: AppUpdates?
  private var window: UndoingWindow?
  private lazy var editor = EditorModel(arranger: arranger, shortcuts: shortcuts)

  init(
    arranger: Arranger, shortcuts: ShortcutKeys, tour: TourGuide, sync: CloudSync?,
    updates: AppUpdates?
  ) {
    self.arranger = arranger
    self.shortcuts = shortcuts
    self.tour = tour
    self.sync = sync
    self.updates = updates
  }

  /// Opens where it was left.
  func show() {
    let window = window ?? makeWindow()
    self.window = window
    window.bringToFront()
  }

  /// Opens the page of all layouts. What it returns can do something with them there.
  @discardableResult
  func showLayouts() -> EditorModel {
    navigation.place.showAllLayouts()
    show()
    return editor
  }

  /// Opens the Layouts tab as it was left, to ask about layouts that come in. The editor may stay.
  func showLayoutsTab() -> EditorModel {
    navigation.place.show(tab: .layouts)
    show()
    return editor
  }

  func showEditor(of layout: LayoutID) {
    editor.open(layout)
    navigation.place.showEditor()
    show()
  }

  /// Opens a page, or the last section of the settings, and marks the row when one is given.
  func showSettings(_ page: WindowPage?, at row: SettingRow?) {
    if let page, let row {
      navigation.place.show(row, on: page)
    } else {
      navigation.place.show(page ?? navigation.place.section)
    }
    show()
  }

  /// Not yet on screen.
  func makeWindow() -> UndoingWindow {
    let content = NSHostingController(
      rootView: MainWindowView(navigation: navigation, editor: editor)
        .environment(navigation)
        .environment(shortcuts)
        .environment(tour)
        .environment(sync)
        .environment(updates))
    // Puts the tabs and the buttons of the editor into the window's own title bar.
    content.sceneBridgingOptions = [.title, .toolbars]
    // Made empty, as a window made around the controller binds its title to the controller's.
    let window = UndoingWindow(
      contentRect: .zero,
      styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
      backing: .buffered, defer: false)
    // Undo changes only a layout that can be seen.
    window.undo = { [navigation, editor] in
      guard navigation.place.showsEditor else { return false }
      editor.undo()
      return true
    }
    window.redo = { [navigation, editor] in
      guard navigation.place.showsEditor else { return false }
      editor.redo()
      return true
    }
    window.contentViewController = content
    window.toolbarStyle = .unified
    window.titlebarSeparatorStyle = .none
    window.isReleasedWhenClosed = false
    window.setContentSize(Self.size)
    window.center()
    clearTitleBar(of: window)
    return window
  }

  /// Nothing scrolls under the bar in the editor. macOS then makes it lighter than the page, with a
  /// line under it.
  private func clearTitleBar(of window: NSWindow) {
    Task { [weak window, navigation] in
      for await showsEditor in Observations({ navigation.place.showsEditor }) {
        window?.titlebarAppearsTransparent = showsEditor
      }
    }
  }
}
