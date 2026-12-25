import AppKit
import ZoneModel

enum MacDisplays {
  @MainActor
  static func current() -> [Display] {
    let managed = ManagedSpaces.current()
    let displays = NSScreen.screens.compactMap { screen -> Display? in
      guard let id = id(of: screen) else {
        Log.desktop.error("A display was left out because macOS gave no identifier for it.")
        return nil
      }
      guard let bounds = ScreenRect(appKit: screen.frame),
        let area = ScreenRect(appKit: screen.visibleFrame)
      else {
        Log.desktop.error("A display was left out because it has no usable area.")
        return nil
      }
      let spaces = managed?.spaces(of: id)
      return Display(
        id: id, name: screen.localizedName, bounds: bounds, usableArea: area,
        currentSpace: spaces?.current, spaces: spaces?.all ?? [])
    }
    return displays.namingTheNameless()
  }

  @MainActor
  static func id(of screen: NSScreen) -> DisplayID? {
    let key = NSDeviceDescriptionKey("NSScreenNumber")
    guard let number = screen.deviceDescription[key] as? CGDirectDisplayID,
      let uuid = CGDisplayCreateUUIDFromDisplayID(number)?.takeRetainedValue(),
      let name = CFUUIDCreateString(nil, uuid)
    else { return nil }
    return DisplayID(rawValue: name as String)
  }
}
