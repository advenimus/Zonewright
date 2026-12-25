import AppKit
import DesktopContract

// Opens the windows the contract suite moves. The contract helper starts it and sends one command
// per line: open, close <window>, raise <window>, hide <window>, minimize <window>, hideapp,
// cover <window> <panel>, extra <window>, greenbutton or hang.
// Each gets a one-line answer. It quits with the helper.

private let windows = FixtureWindows()

private func answer(_ line: String) -> String {
  let words = line.split(separator: " ").map(String.init)
  switch words.first {
  case "open":
    return DispatchQueue.main.sync { windows.reopen() }
  case "close":
    guard let window = words.last.flatMap(FixtureWindow.init) else { return "unknown window" }
    return DispatchQueue.main.sync { windows.close(window) }
  case "raise":
    guard let window = words.last.flatMap(FixtureWindow.init) else { return "unknown window" }
    return DispatchQueue.main.sync { windows.raise(window) }
  case "hide":
    guard let window = words.last.flatMap(FixtureWindow.init) else { return "unknown window" }
    return DispatchQueue.main.sync { windows.hide(window) }
  case "minimize":
    guard let window = words.last.flatMap(FixtureWindow.init) else { return "unknown window" }
    return DispatchQueue.main.sync { windows.minimize(window) }
  case "hideapp":
    return DispatchQueue.main.sync { windows.hideApp() }
  case "cover":
    guard words.count == 3, let window = FixtureWindow(rawValue: words[1]),
      let panel = FixturePanel(rawValue: words[2])
    else { return "unknown window or panel" }
    return DispatchQueue.main.sync { windows.cover(window, with: panel) }
  case "extra":
    guard let window = words.last.flatMap(ExtraWindow.init) else { return "unknown window" }
    return DispatchQueue.main.sync { windows.open(window) }
  case "greenbutton":
    return DispatchQueue.main.sync { windows.greenButtonClicks() }
  case "hang":
    DispatchQueue.main.async { Thread.sleep(forTimeInterval: 4) }
    return "ok"
  default:
    return "unknown command"
  }
}

Thread.detachNewThread {
  while let line = readLine() {
    print(answer(line))
    fflush(stdout)
  }
  exit(EXIT_SUCCESS)
}

NSApplication.shared.run()
