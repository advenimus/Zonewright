import Foundation

extension String {
  /// This text as the name of a layout or a zone: without line breaks and other control characters,
  /// those that turn the text around them, and the spaces around it. Empty when that is all it was.
  public var asName: String {
    var shown = UnicodeScalarView()
    shown.append(contentsOf: unicodeScalars.filter { !$0.isHiddenControl })
    return String(shown).trimmingCharacters(in: .whitespacesAndNewlines)
  }
}

extension Unicode.Scalar {
  fileprivate var isHiddenControl: Bool {
    switch properties.generalCategory {
    case .control, .lineSeparator, .paragraphSeparator: true
    default: properties.isBidiControl
    }
  }
}
