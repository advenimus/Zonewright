import DesktopKit
import Library

extension DragChord {
  var keys: ModifierKeys {
    switch self {
    case .function: .function
    case .controlOption: [.control, .option]
    case .controlCommand: [.control, .command]
    case .optionCommand: [.option, .command]
    }
  }
}
