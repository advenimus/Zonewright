import AppKit
import Library
import SwiftUI
import ZoneModel

/// Layouts going into and out of files and links.
extension EditorModel {
  /// Reads the files and shows what is in them. Nothing is changed until the person says so.
  /// Layouts and shortcuts are each asked about on their own, so layouts go first.
  func offerImport(of files: [URL]) {
    var layouts: [ZoneModel.Layout] = []
    var shortcuts: [(file: String, found: RectangleShortcuts)] = []
    var problems: [String] = []
    for file in files {
      do throws(LayoutFileError) {
        switch try ImportedFile(contentsOf: file) {
        case .layouts(let found): layouts += found
        case .rectangle(let found): shortcuts.append((file.lastPathComponent, found))
        }
      } catch {
        problems.append(SharingText.cannotImport(file.lastPathComponent, because: error))
      }
    }
    let waiting = shortcuts.dropFirst(layouts.isEmpty ? 1 : 0).map {
      SharingText.importOnItsOwn($0.file)
    }
    if !layouts.isEmpty {
      sheet = .importing(ImportOffer(layouts: layouts, problems: problems + waiting))
    } else if let first = shortcuts.first {
      sheet = .importingShortcuts(
        ShortcutOffer(shortcuts: first.found, problems: problems + waiting))
    } else if !problems.isEmpty {
      failure = problems.joined(separator: "\n")
    }
  }

  func take(_ plan: ShortcutImport) {
    attempt { () throws(LibraryError) in
      try library.saveShortcuts(plan.choices)
      say(SharingText.shortcutsChanged(plan.changes.count))
    }
  }

  func chooseFilesToImport() async {
    offerImport(of: await LayoutPanels.files())
  }

  func offerImport(ofLink link: String) {
    offer(Result { () throws(LayoutLinkError) in try LayoutLink.layout(in: link) })
  }

  /// Shows the layout a link holds, or says why it holds none. Nothing is added until the person
  /// says so.
  func offer(_ linked: Result<ZoneModel.Layout, LayoutLinkError>) {
    switch linked {
    case .success(let layout):
      sheet = .importing(ImportOffer(layouts: [layout], problems: []))
    case .failure(let error):
      failure = SharingText.cannotAdd(linkBecause: error)
    }
  }

  func addFromCopiedLink() {
    offerImport(ofLink: NSPasteboard.general.string(forType: .string) ?? "")
  }

  func copyLink(to layout: ZoneModel.Layout) {
    do throws(LayoutLinkError) {
      let link = try LayoutLink.web(for: layout)
      NSPasteboard.general.clearContents()
      guard NSPasteboard.general.setString(link, forType: .string) else {
        failure = SharingText.clipboardRefused
        return
      }
      say(SharingText.linkCopied(layout.name))
    } catch {
      failure = SharingText.cannotCopyLink(because: error)
    }
  }

  func addImported(_ layouts: [ZoneModel.Layout]) {
    attempt { () throws(LibraryError) in
      if let first = try library.add(copiesOf: layouts).first { open(first) }
    }
  }

  /// Asks where to save the layouts and saves them. Returns false when the person cancels.
  func export(_ layouts: [ZoneModel.Layout]) async throws(LayoutFileError) -> Bool {
    let name = SharingText.fileName(for: layouts)
    guard let file = await LayoutPanels.destination(suggesting: name) else { return false }
    try LayoutFile.write(layouts, to: file)
    return true
  }

  func exportOne(_ layout: ZoneModel.Layout) async {
    do throws(LayoutFileError) {
      _ = try await export([layout])
    } catch {
      failure = SharingText.cannotExport(because: error)
    }
  }

  func say(_ words: String) {
    confirmation = Confirmation(text: words)
    AccessibilityNotification.Announcement(words).post()
  }
}
