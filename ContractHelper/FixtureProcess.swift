import Foundation
import ZoneModel

enum FixtureError: Error {
  case notFound
  case stopped
  case answer(String)
  case windowsNotShown
  case notInFront
  case stillShown
}

/// The running fixture app. It quits when this process does, because its input then ends.
final class FixtureProcess: Sendable {
  let app: AppID
  let url: URL
  let identifier: pid_t
  private let commands: FileHandle
  private let answers: AsyncThrowingStream<String, any Error>

  init() throws {
    url = Bundle.main.bundleURL.deletingLastPathComponent()
      .appending(path: "Zonewright Fixture.app")
    guard let bundle = Bundle(url: url), let executable = bundle.executableURL,
      let bundleIdentifier = bundle.bundleIdentifier
    else { throw FixtureError.notFound }
    app = AppID(rawValue: bundleIdentifier)

    let input = Pipe()
    let output = Pipe()
    let process = Process()
    process.executableURL = executable
    process.standardInput = input
    process.standardOutput = output
    try process.run()
    identifier = process.processIdentifier

    commands = input.fileHandleForWriting
    let lines = output.fileHandleForReading.bytes.lines
    answers = AsyncThrowingStream { continuation in
      Task {
        do {
          for try await line in lines { continuation.yield(line) }
          continuation.finish()
        } catch {
          continuation.finish(throwing: error)
        }
      }
    }
  }

  func send(_ command: String) async throws -> String {
    try commands.write(contentsOf: Data("\(command)\n".utf8))
    for try await answer in answers { return answer }
    throw FixtureError.stopped
  }

  func expectOK(_ command: String) async throws {
    let answer = try await send(command)
    guard answer == "ok" else { throw FixtureError.answer(answer) }
  }

  func quit() {
    try? commands.close()
  }
}
