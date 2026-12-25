public enum GeometryError: Error, Equatable {
  case emptySize
  case notFinite
  case outsideUsableArea
}

func requireFiniteRectangle(x: Double, y: Double, width: Double, height: Double) throws {
  guard x.isFinite, y.isFinite, width.isFinite, height.isFinite else {
    throw GeometryError.notFinite
  }
  guard width > 0, height > 0 else {
    throw GeometryError.emptySize
  }
}
