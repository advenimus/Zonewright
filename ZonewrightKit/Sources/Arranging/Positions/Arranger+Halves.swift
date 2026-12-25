import DesktopKit
import ZoneModel

extension Arranger {
  func moveFocusedWindow(toHalf position: FixedPosition, along side: Side) async -> Outcome {
    await actOnFocusedWindowAndArea { window, area in
      let earlier = halfCycle
      let step = earlier?.nextStep(for: window) ?? 0
      let frame = area.part(along: side, share: HalfCycle.shares[step])
      let cycle = HalfCycle(position: position, window: window.id, step: step, placed: frame)
      // Known before the window has arrived, as the next command may come sooner than that.
      halfCycle = cycle
      let result = await place([(window, frame)])[0]
      if halfCycle == cycle { halfCycle = cycle.after(result) ?? earlier }
      return outcome(of: result, for: window.id)
    }
  }
}

extension HalfCycle {
  /// Nil when the window did not take this step.
  fileprivate func after(_ result: PlacementResult) -> HalfCycle? {
    switch result {
    case .placed, .superseded: self
    case .adjusted(let taken):
      HalfCycle(position: position, window: window, step: step, placed: taken)
    case .refused, .gone, .needsAccess: nil
    }
  }
}
