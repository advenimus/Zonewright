import Foundation
import OSLog

/// One library file on disk, with a copy of it as it last read well.
struct RecordFile {
  static let deleteMarkersLast = 90.0 * 24 * 60 * 60

  let name: LibraryNotice.File
  private let folder: URL
  private let url: URL
  private let lastGood: URL
  private let forms: RecordForms
  private(set) var records: RecordList
  private(set) var isWritable = true
  /// What the person is to be told about this file, if anything.
  private(set) var problem: LibraryNotice.Problem?

  /// Reads the file in the folder. A damaged one is set aside under a dated name and the last good
  /// copy takes its place, as it does for a missing one. `start` then adds what a new file has.
  init(
    _ name: LibraryNotice.File, in folder: URL, forms: RecordForms, now: Date,
    start: (inout RecordList) throws(LibraryError) -> Void = { _ in }
  ) {
    self.name = name
    self.folder = folder
    self.forms = forms
    records = RecordList(forms: forms)
    url = folder.appending(path: "\(name.fileName).json")
    lastGood = folder.appending(path: "\(name.fileName).last-good.json")
    var lock: FolderLock?
    do {
      lock = try FolderLock(folder)
    } catch {
      // What is there can still be shown. A change needs the lock.
      Log.library.error("The library folder could not be locked: \(error, privacy: .private)")
    }
    defer { lock?.release() }
    loadUnderLock(now: now)
    add(start)
  }

  /// Makes a change to what is on disk now, which another running copy may have written, and only
  /// then takes it on. So what is shown is what is on disk, even when the change is refused.
  mutating func change<Result>(
    now: Date, _ edit: (inout RecordList) throws(LibraryError) -> Result
  ) throws(LibraryError) -> Result {
    guard isWritable else { throw .readOnly }
    let lock = try lockForChange()
    defer { lock.release() }
    loadUnderLock(now: now)
    guard isWritable else { throw .readOnly }
    var next = records
    let result = try edit(&next)
    guard next.entries != records.entries else { return result }
    next.removeDeleteMarkers(before: now - Self.deleteMarkersLast)
    do {
      try write(RecordFormat.data(for: next))
    } catch {
      Log.library.error("A library file could not be written: \(error, privacy: .private)")
      throw .saveFailed
    }
    records = next
    return result
  }

  private func lockForChange() throws(LibraryError) -> FolderLock {
    do {
      return try FolderLock(folder)
    } catch {
      Log.library.error("The library folder could not be locked: \(error, privacy: .private)")
      throw .saveFailed
    }
  }

  /// What is added is kept even when it cannot be written now, so that the next change writes it too.
  private mutating func add(_ start: (inout RecordList) throws(LibraryError) -> Void) {
    guard isWritable else { return }
    do {
      let read = records.entries
      try start(&records)
      guard records.entries != read else { return }
      try write(RecordFormat.data(for: records))
    } catch {
      Log.library.error("A new library file could not be written: \(error, privacy: .private)")
    }
  }

  /// Leaves the records as they are when there is nothing to read.
  mutating func loadUnderLock(now: Date) {
    let data: Data
    do {
      data = try Data(contentsOf: url)
    } catch CocoaError.fileReadNoSuchFile {
      return recoverMissing(now: now)
    } catch {
      return refuseUnreadable(because: error)
    }
    switch RecordFormat.content(of: data, in: forms) {
    case .current(let read):
      records = read
      keepLastGood(data)
    case .newer(let read):
      records = read
      refuseToWrite(.newerVersion)
    case .damaged:
      recoverDamaged(now: now)
    }
  }

  private mutating func recoverDamaged(now: Date) {
    Log.library.error("A library file is damaged.")
    do {
      // Copied, not moved, so that the file is never missing and taken for a first run.
      recover(damaged: try copy(url, toDatedName: "damaged", now: now), now: now)
    } catch {
      refuseUnreadable(because: error)
    }
  }

  private mutating func recoverMissing(now: Date) {
    guard FileManager.default.fileExists(atPath: lastGood.path) else { return }
    Log.library.error("A library file is missing beside its last good copy.")
    recover(damaged: nil, now: now)
  }

  /// Puts the last good copy in the place of the file, which was set aside when it was damaged.
  private mutating func recover(damaged aside: URL?, now: Date) {
    do {
      switch lastGoodContent {
      case .current(let read):
        records = read
        problem = aside.map(LibraryNotice.Problem.restored) ?? .restoredMissing
      case .newer(let read):
        records = read
        return refuseToWrite(.newerVersion)
      case .damaged, nil:
        let previous = try keepLastGoodAside(now: now)
        if records.entries.isEmpty {
          problem = (aside ?? previous).map(LibraryNotice.Problem.startedOver)
        } else {
          // What this copy read before is then the last that was good.
          problem = aside.map(LibraryNotice.Problem.restored) ?? .restoredMissing
        }
      }
      try write(RecordFormat.data(for: records))
    } catch {
      refuseUnreadable(because: error)
    }
  }

  /// For a copy that is about to be written over without having been loaded.
  private func keepLastGoodAside(now: Date) throws -> URL? {
    guard FileManager.default.fileExists(atPath: lastGood.path) else { return nil }
    return try copy(lastGood, toDatedName: "previous", now: now)
  }

  private var lastGoodContent: RecordFormat.Content? {
    (try? Data(contentsOf: lastGood)).map { RecordFormat.content(of: $0, in: forms) }
  }

  private func write(_ data: Data) throws {
    try data.write(to: url, options: .atomic)
    keepLastGood(data)
  }

  private func keepLastGood(_ data: Data) {
    guard (try? Data(contentsOf: lastGood)) != data else { return }
    do {
      try data.write(to: lastGood, options: .atomic)
    } catch {
      // The file itself is written, so nothing the person did is lost.
      Log.library.error("The last good copy could not be written: \(error, privacy: .private)")
    }
  }

  private func copy(_ source: URL, toDatedName label: String, now: Date) throws -> URL {
    let date = now.formatted(
      .iso8601.year().month().day().time(includingFractionalSeconds: false)
        .timeSeparator(.omitted))
    let stem = "\(name.fileName).\(label)-\(date)"
    var target = folder.appending(path: "\(stem).json")
    var number = 1
    while FileManager.default.fileExists(atPath: target.path) {
      number += 1
      target = folder.appending(path: "\(stem)-\(number).json")
    }
    try FileManager.default.copyItem(at: source, to: target)
    return target
  }

  /// For a file that cannot be read or replaced. It is left alone, and the last good copy is shown.
  private mutating func refuseUnreadable(because error: any Error) {
    var problem = LibraryNotice.Problem.unreadable
    switch lastGoodContent {
    case .current(let read), .newer(let read):
      records = read
      problem = .unreadableShowingLastGood
    case .damaged, nil:
      break
    }
    refuseToWrite(problem, because: error)
  }

  private mutating func refuseToWrite(
    _ problem: LibraryNotice.Problem, because error: (any Error)? = nil
  ) {
    if let error {
      Log.library.error("A library file is now read-only: \(error, privacy: .private)")
    }
    self.problem = problem
    isWritable = false
  }
}
