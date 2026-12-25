import Foundation

/// What a zonewright link asks for. Any web page or app can open one, so this is the only reader of
/// them, and nothing is done for a link that is not one of these cases.
public enum AppLink: Hashable, Sendable {
  case run(LinkAction)
  case addLayout(Layout)
  case refused(LinkRefusal)

  public static let maximumActionBytes = 2 * 1024

  private static let actionPrefix = "zonewright://run/"

  public init(_ link: String) {
    let link = link.trimmingCharacters(in: .whitespacesAndNewlines)
    guard link.hasPrefix(Self.actionPrefix) else {
      do throws(LayoutLinkError) {
        self = .addLayout(try LayoutLink.layout(in: link))
      } catch {
        self = .refused(error == .notLayoutLink ? .notKnown : .layout(error))
      }
      return
    }
    guard link.utf8.count <= Self.maximumActionBytes else {
      self = .refused(.actionTooLong)
      return
    }
    self = LinkAction(URLComponents(string: link)).map(AppLink.run) ?? .refused(.badAction)
  }
}

/// The only things a link can run. Names are those the person gave, and a display is named by what
/// macOS calls it or by its number from the left.
public enum LinkAction: Hashable, Sendable {
  case moveToZone(Int, display: String?)
  case switchLayout(String, display: String?)
  case runScene(String)
}

public enum LinkRefusal: Hashable, Sendable {
  case layout(LayoutLinkError)
  /// A link to run something that is not listed, or with a part that is missing, repeated, unknown
  /// or out of range.
  case badAction
  case actionTooLong
  /// Not a link of a kind Zonewright has.
  case notKnown
}

extension LinkAction {
  fileprivate init?(_ link: URLComponents?) {
    guard let link, link.user == nil, link.password == nil, link.port == nil, link.fragment == nil,
      let values = Self.values(of: link.queryItems ?? [])
    else { return nil }
    let display = values["display"]
    switch (link.path, Set(values.keys).subtracting(["display"])) {
    case ("/move-to-zone", ["zone"]):
      guard let number = values["zone"].flatMap(Self.zoneNumber) else { return nil }
      self = .moveToZone(number, display: display)
    case ("/switch-layout", ["name"]):
      self = .switchLayout(values["name", default: ""], display: display)
    case ("/run-scene", ["name"]) where display == nil:
      self = .runScene(values["name", default: ""])
    default:
      return nil
    }
  }

  /// Nil when a part is repeated, empty or longer than a name may be.
  private static func values(of items: [URLQueryItem]) -> [String: String]? {
    var values: [String: String] = [:]
    for item in items {
      let value = item.value?.asName ?? ""
      guard values[item.name] == nil, !value.isEmpty, value.count <= LayoutFile.maximumNameLength
      else { return nil }
      values[item.name] = value
    }
    return values
  }

  private static func zoneNumber(_ text: String) -> Int? {
    guard text.allSatisfy({ ("0"..."9").contains($0) }), let number = Int(text),
      (1...LayoutFile.maximumZones).contains(number)
    else { return nil }
    return number
  }
}
