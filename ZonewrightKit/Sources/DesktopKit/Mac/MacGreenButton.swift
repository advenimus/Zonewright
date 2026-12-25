import AppKit
@preconcurrency import ApplicationServices
import ZoneModel

extension MacDesktop {
  public func greenButton(at point: ScreenPoint) async -> GreenButton? {
    guard let id = await ServerWindow.grabbable(at: point), let window = ServerWindow.find(id),
      GreenButton.mayBe(at: point, in: window.frame), MacAccess.covers(window.app),
      !ServerWindow.isGreenButtonMenuShown
    else { return nil }
    return await queues.run(for: window.owner) { [self] () -> GreenButton? in
      do throws(AccessibilityFailure) {
        guard let element = try element(for: window), try !element.isFullScreen(),
          let frame = try element.greenButtonFrame(), frame.contains(point)
        else { return nil }
        return GreenButton(window: window.id, frame: frame)
      } catch {
        Log.desktop.info(
          "Could not tell a green button: \(String(describing: error), privacy: .public)")
        return nil
      }
    }
  }
}

extension GreenButton {
  /// How far in from a top corner the buttons of a window can reach, large toolbars included.
  private static let widestButtons = 140.0

  /// Judged by the window's frame alone, so that apps are asked only about their title bar's corners.
  /// Buttons are on the right in right-to-left languages.
  fileprivate static func mayBe(at point: ScreenPoint, in frame: ScreenRect) -> Bool {
    frame.contains(point) && point.y < frame.y + TitleArea.tallest
      && (point.x < frame.x + widestButtons || point.x >= frame.x + frame.width - widestButtons)
  }
}

extension ServerWindow {
  /// A process of macOS draws the menu, for whichever app the button is in.
  private static let menuDrawer = "ThemeWidgetControlViewService"

  fileprivate static var isGreenButtonMenuShown: Bool {
    let list = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID)
    return (list as? [[CFString: Any]] ?? []).contains {
      $0[kCGWindowOwnerName] as? String == menuDrawer
        && $0[kCGWindowLayer] as? Int == NSWindow.Level.popUpMenu.rawValue
    }
  }
}

extension AccessibilityElement {
  fileprivate func isFullScreen() throws(AccessibilityFailure) -> Bool {
    do {
      return try flag("AXFullScreen")
    } catch .unsupported {
      return false
    }
  }

  /// A window that can fill the screen names its green button another way than one that only zooms.
  fileprivate func greenButtonFrame() throws(AccessibilityFailure) -> ScreenRect? {
    for attribute in [kAXFullScreenButtonAttribute, kAXZoomButtonAttribute] {
      do {
        return try element(of: attribute).frame()
      } catch .unsupported {
        continue
      }
    }
    return nil
  }
}
