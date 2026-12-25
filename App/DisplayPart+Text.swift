import Arranging

/// How buttons for the halves and fill look and read.
extension DisplayPart {
  var name: String {
    switch self {
    case .half(.left): "Left Half"
    case .half(.right): "Right Half"
    case .half(.top): "Top Half"
    case .half(.bottom): "Bottom Half"
    case .fill: "Fill"
    }
  }

  var caption: String {
    switch self {
    case .half(.left): "Left"
    case .half(.right): "Right"
    case .half(.top): "Top"
    case .half(.bottom): "Bottom"
    case .fill: "Fill"
    }
  }

  var symbol: String {
    switch self {
    case .half(.left): "rectangle.lefthalf.filled"
    case .half(.right): "rectangle.righthalf.filled"
    case .half(.top): "rectangle.tophalf.filled"
    case .half(.bottom): "rectangle.bottomhalf.filled"
    case .fill: "rectangle.fill"
    }
  }
}
