import Foundation

extension Bundle {
  var projectPage: URL? {
    (object(forInfoDictionaryKey: "ZonewrightProjectPage") as? String).flatMap(URL.init(string:))
  }
}
