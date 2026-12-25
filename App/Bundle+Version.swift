import Foundation

extension Bundle {
  var version: String {
    guard let version = object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else {
      preconditionFailure("The app bundle has no version. Check MARKETING_VERSION.")
    }
    return version
  }
}
