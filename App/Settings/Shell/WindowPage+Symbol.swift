import Library

extension WindowPage {
  var symbol: String {
    switch self {
    case .layouts: "rectangle.split.3x1"
    case .general: "gearshape"
    case .snapping: "macwindow.and.cursorarrow"
    case .shortcuts: "keyboard"
    case .automation: "wand.and.sparkles"
    case .about: "info.circle"
    }
  }
}
