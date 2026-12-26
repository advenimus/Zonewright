extension Double {
  func limited(to range: ClosedRange<Double>, fallback: Double) -> Double {
    isNaN ? fallback : min(max(self, range.lowerBound), range.upperBound)
  }
}
