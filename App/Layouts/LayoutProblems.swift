import Arranging
import Library
import SwiftUI

/// What is wrong with the files of the library, and which layouts in use are gone.
struct LayoutProblems: View {
  let arranger: Arranger

  private var library: Library { arranger.library }

  var body: some View {
    ForEach(library.notices, id: \.self) { LibraryNoticeBanner(notice: $0) }
    ForEach(arranger.displays.filter { library.hasLostLayout(for: $0.id) }) { display in
      PageNotice(
        LayoutsText.lostLayout(
          of: display.name, nowUsing: library.layout(for: display.id).name))
    }
    ForEach(SpacesText.lostLayouts(in: arranger), id: \.self) { PageNotice($0) }
  }
}

/// Says what was wrong with a library file, and shows where the damaged one is.
struct LibraryNoticeBanner: View {
  let notice: LibraryNotice

  var body: some View {
    PageNotice(LayoutsText.message(for: notice)) {
      if let damaged = notice.damagedFile {
        Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([damaged]) }
      }
    }
  }
}
