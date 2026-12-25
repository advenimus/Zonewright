import Arranging
import ZoneModel

/// The words of the notice about one missing access.
struct AccessNoticeText {
  let title: String
  let explanation: String

  init(_ request: AccessRequest) {
    switch request {
    case .app(let app):
      let name = app.appName
      title = "Zonewright can't move \(name ?? "this app") yet"
      explanation =
        "To allow it, open System Settings and click the info button (i) next to Zonewright. "
        + "Then add \(name ?? "the app")."
    case .apps(let apps):
      let names = apps.map { $0.appName ?? "one more app" }.formatted(.list(type: .and))
      title = "Zonewright can't move some apps yet"
      explanation =
        "To allow them, open System Settings and click the info button (i) next to Zonewright. "
        + "Then add \(names)."
    case .allApps:
      title = "Zonewright can't move this app yet"
      explanation =
        "This app can't be added by itself, so Zonewright needs access to all apps. Open System "
        + "Settings and click the info button (i) next to Zonewright. Then turn on Control Your "
        + "Entire Mac and All Apps."
    }
  }
}
