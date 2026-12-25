import ZoneModel

/// A choice about one app.
public struct AppRule: Identifiable, Hashable, Sendable {
  public enum Action: Hashable, Sendable {
    /// Leaves its windows alone, but for commands given for one of them.
    case ignore
    /// Places its new windows in this zone on this display, or on the main one while that is not
    /// connected. The zone counts whichever layout the display uses.
    case place(ZoneID, DisplayID)
  }

  public let app: AppID
  public let action: Action
  public var id: AppID { app }

  public init(app: AppID, action: Action) {
    self.app = app
    self.action = action
  }
}
