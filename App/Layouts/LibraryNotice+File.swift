import Foundation
import Library

extension LibraryNotice {
  /// Where the damaged file was kept, if one was.
  var damagedFile: URL? {
    switch problem {
    case .restored(let file), .startedOver(let file): file
    case .restoredMissing, .newerVersion, .unreadable, .unreadableShowingLastGood: nil
    }
  }
}
