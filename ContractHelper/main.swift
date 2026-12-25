import AppKit

// Runs the desktop contract suite against real macOS, with its own access, so the terminal that
// starts it never needs any. Use scripts/contract-tests.sh.

private let longestRun = 300.0

Task {
  do {
    let succeeded =
      if CommandLine.arguments.contains("--drag") {
        try await DragRun().run()
      } else {
        try await ContractRun(asksForAccess: CommandLine.arguments.contains("--ask")).run()
      }
    exit(succeeded ? EXIT_SUCCESS : EXIT_FAILURE)
  } catch {
    print("RESULT failed: \(error)")
    exit(EXIT_FAILURE)
  }
}

DispatchQueue.main.asyncAfter(deadline: .now() + longestRun) {
  print("RESULT failed: the run took too long.")
  exit(EXIT_FAILURE)
}

NSApplication.shared.run()
