import Foundation

extension Library {
  /// Delete markers from before this have done their work.
  var deleteMarkerLimit: Date { now() - RecordFile.deleteMarkersLast }

  /// Takes what is newer, and returns all this Mac then has of these kinds. When that leaves no
  /// layout, this Mac gets one of its own.
  func take(
    _ incoming: [SyncItem], of kinds: Set<RecordKind>
  ) throws(LibraryError) -> [SyncItem] {
    try changeLayouts { saved, stamp throws(LibraryError) in
      do {
        try saved.take(incoming, markersSince: deleteMarkerLimit)
      } catch {
        throw .saveFailed
      }
      let longAgo = Stamp(modified: Stamp.longAgo, device: stamp.device)
      try saved.addStartingLayoutsIfNone(startingLayouts, longAgo)
      return saved.syncItems(of: kinds)
    }
  }
}
