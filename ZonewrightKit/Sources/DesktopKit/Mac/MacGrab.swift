import AppKit
import ZoneModel

/// Lets a person take hold of windows by any part, from when it is made until `stop`.
@MainActor
final class MacGrab {
  let keys: GrabKeys
  /// The apps whose windows cannot be taken hold of.
  var leftAlone: Set<AppID> = []
  private var tap: GrabTap?
  private var onNews: (([InputEvent]) -> Void)?
  private var releaseWatch: Any?

  /// Nil when macOS does not allow it.
  init?(with keys: GrabKeys, onNews: @escaping ([InputEvent]) -> Void) {
    self.keys = keys
    self.onNews = onNews
    let tap = GrabTap(
      with: keys,
      onPress: { [weak self] press, point in
        DispatchQueue.main.async {
          MainActor.assumeIsolated {
            guard let self else { return }
            let window = ServerWindow.grabbable(at: point, except: self.leftAlone)
            self.tap?.hear(window: window, under: press)
          }
        }
      },
      onNews: { [weak self] news in
        DispatchQueue.main.async { MainActor.assumeIsolated { self?.tell(news) } }
      })
    self.tap = tap
    guard tap.start() else { return nil }
  }

  var isOn: Bool { tap?.isOn == true }

  func stop() {
    if let tap { tell(tap.stop()) }
    tap = nil
    onNews = nil
    stopWatchingForRelease()
  }

  private func tell(_ news: [InputEvent]) {
    for event in news {
      switch event {
      case .windowGrabbed: watchForRelease()
      case .pointerUp: stopWatchingForRelease()
      case .pointerDown, .pointerDragged, .dragCancelled: break
      }
    }
    if !news.isEmpty { onNews?(news) }
  }

  /// A release can go missing, as when the screen locks. The pointer then moves without dragging,
  /// which it cannot do while the button is down.
  private func watchForRelease() {
    guard releaseWatch == nil else { return }
    releaseWatch = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in
      MainActor.assumeIsolated {
        guard let self, let tap = self.tap, !GrabTap.isButtonDown else { return }
        self.tell(tap.missReleaseOfDrag())
      }
    }
  }

  private func stopWatchingForRelease() {
    if let releaseWatch { NSEvent.removeMonitor(releaseWatch) }
    releaseWatch = nil
  }
}
