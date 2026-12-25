import DesktopKit
import Foundation

extension MacDesktop {
  private static let contractTilingDomain = "io.github.advenimus.zonewright.contract-tiling"

  /// The real desktop, but for the switches for window tiling. Those are in a file of their own, so
  /// that no check changes how the Mac works.
  static func forContract(matching: WindowMatching = .byIdentifier) -> MacDesktop {
    MacDesktop(matching: matching, tilingDomain: contractTilingDomain)
  }

  /// Switches that nobody has touched are on.
  static func forgetContractTiling() {
    UserDefaults.standard.removePersistentDomain(forName: contractTilingDomain)
  }
}
