import AppKit
import Arranging
import DesktopKit
import Observation
import SwiftUI
import ZoneModel

/// Opens the panel under the icon in the menu bar, and closes it when a menu would close.
@MainActor
final class MenuBarPanel: AppPart {
  /// The app in front gets this long to say which window has focus before the panel takes its keys.
  /// For a slower one the panel shows its front window, and takes the answer when it comes.
  private static let longestWaitForWindow = Duration.milliseconds(100)
  /// One press can be told of twice, as by the icon and as a press outside the panel.
  private static let samePress = 0.2

  private let model: PanelModel
  private let icon = MenuBarIcon()
  private var window: KeyPanel?
  private var pressesOutside: Any?
  private var closedAt: TimeInterval?
  /// Kept after it closes, as what was chosen in it may still be under way.
  private var moreMenu: NSMenu?
  /// The menus of the panel itself that are open.
  private var openMenus = 0
  private var arranger: Arranger { model.arranger }

  init(controller: AppController) {
    model = PanelModel(controller: controller)
    model.onClose = { [weak self] in self?.close() }
    model.onMenu = { [weak self] in self?.openMenu() }
    icon.onPress = { [weak self] in self?.toggle() }
    icon.onLeave = { [weak self] in
      if self?.openMenus == 0 { self?.close() }
    }
  }

  func start() {
    icon.show(arranger.access)
    Task {
      for await access in Observations({ [arranger] in arranger.access }) { icon.show(access) }
    }
    Task {
      // The Arranger closes it too, as when the Space changes.
      for await opening in Observations({ [arranger] in arranger.panel?.id }) where opening == nil {
        close()
      }
    }
    followMenus()
  }

  // MARK: Opening and closing

  private func toggle() {
    let now = ProcessInfo.processInfo.systemUptime
    let isPressThatClosed = closedAt.map { now - $0 < Self.samePress } ?? false
    if arranger.panel != nil || isPressThatClosed { return close() }
    guard let iconPlace = icon.place else { return icon.release() }
    let middle = iconPlace.center
    let display = arranger.displays.first { $0.bounds.contains(middle) } ?? arranger.displays.first
    guard let display else { return icon.release() }
    icon.setLooksPressed(true)
    arranger.openPanel(at: middle)
    let opening = arranger.panel?.id
    let place = PanelPlace(under: iconPlace, in: display.usableArea)
    Task {
      await arranger.readPanelWindow()
      show(opening, at: place)
      await arranger.readPanelWindowAccess()
    }
    Task {
      try? await Task.sleep(for: Self.longestWaitForWindow)
      show(opening, at: place)
    }
  }

  private func show(_ opening: UUID?, at place: PanelPlace) {
    guard window == nil, let opening, arranger.panel?.id == opening else { return }
    let panel = KeyPanel(title: "Zonewright")
    let content = FirstClickHostingView(
      rootView: PanelView(model: model, tallest: place.tallest) { [weak panel] size in
        panel?.take(size, at: place)
      })
    let size = content.fittingSize
    // From here on the panel follows the view, and not the other way round.
    content.sizingOptions = []
    panel.contentView = content
    panel.animationBehavior = .none
    panel.take(size, at: place)
    panel.onKey = { [model] event in
      guard let key = PanelKey(event) else { return false }
      model.press(key)
      return true
    }
    panel.onResignKey = { [weak self] in
      if self?.openMenus == 0 { self?.close() }
    }
    window = panel
    panel.orderFrontRegardless()
    arranger.panelTakesKeys()
    panel.makeKey()
    pressesOutside = NSEvent.addGlobalMonitorForEvents(
      matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
    ) { [weak self] _ in
      MainActor.assumeIsolated {
        if self?.openMenus == 0 { self?.close() }
      }
    }
    model.sayOpened()
  }

  private func close() {
    arranger.closePanel()
    guard let closing = window else { return icon.release() }
    window = nil
    closedAt = ProcessInfo.processInfo.systemUptime
    pressesOutside.map(NSEvent.removeMonitor)
    pressesOutside = nil
    closing.close()
    icon.release()
  }

  // MARK: Its menus

  /// Under the "..." button, which is in the last corner of the panel.
  private func openMenu() {
    guard let content = window?.contentView else { return }
    let corner = model.menuButton
    let menu = NSHostingMenu(rootView: PanelMenu(model: model))
    moreMenu = menu
    menu.popUp(positioning: nil, at: NSPoint(x: corner.minX, y: corner.maxY + 4), in: content)
  }

  /// The panel stays while a menu that was opened in it is open. The menu bar of Zonewright itself is
  /// not one of those. Told at once, as what comes of a menu that opens has to be told apart from a
  /// person who turns away.
  private func followMenus() {
    follow(NSMenu.didBeginTrackingNotification) { panel, isOwnMenuBar in
      if isOwnMenuBar { panel.close() } else { panel.openMenus += 1 }
    }
    follow(NSMenu.didEndTrackingNotification) { panel, isOwnMenuBar in
      if !isOwnMenuBar { panel.menuDidClose() }
    }
  }

  private func menuDidClose() {
    openMenus = max(openMenus - 1, 0)
    if openMenus == 0, window?.isKeyWindow == false { close() }
  }

  private func follow(
    _ name: Notification.Name, _ act: @escaping @MainActor (MenuBarPanel, Bool) -> Void
  ) {
    NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) {
      [weak self] note in
      let menu = (note.object as? NSMenu).map(ObjectIdentifier.init)
      MainActor.assumeIsolated {
        if let self { act(self, menu == NSApp.mainMenu.map(ObjectIdentifier.init)) }
      }
    }
  }
}

extension KeyPanel {
  /// Takes the size of what is in it, and hangs from its place.
  fileprivate func take(_ size: CGSize, at place: PanelPlace) {
    guard let frame = place.frame(width: size.width, height: size.height).flatMap(NSRect.init),
      frame != self.frame
    else { return }
    setFrame(frame, display: true)
    invalidateShadow()
  }
}

extension PanelKey {
  fileprivate init?(_ event: NSEvent) {
    let held = KeyModifiers(event.modifierFlags)
    // With Command held, a keyboard for another script types the letters that shortcuts go by.
    let typed = held.contains(.command) ? event.characters : event.charactersIgnoringModifiers
    self.init(keyCode: event.keyCode, typed: typed, held: held, isRepeat: event.isARepeat)
  }
}
