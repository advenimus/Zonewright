import DesktopKit
import Library

/// The keys a person holds while dragging to snap a window, as input events tell of them.
struct DragKeys: Hashable {
  /// Shows the zones.
  let snap: ModifierKeys
  /// Held with the snap key, makes one window cover every zone the pointer touches.
  let span: ModifierKeys

  init(_ settings: SnapSettings) {
    snap = settings.snapKey.keys
    span = settings.spanKey.keys
  }
}

extension Arranger {
  var dragKeys: DragKeys { DragKeys(snapSettings) }
}

extension DragKey {
  fileprivate var keys: ModifierKeys {
    switch self {
    case .shift: .shift
    case .control: .control
    case .option: .option
    case .command: .command
    case .function: .function
    }
  }
}
