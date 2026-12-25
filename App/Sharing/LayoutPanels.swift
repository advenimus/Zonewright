import AppKit
import UniformTypeIdentifiers

/// The system's panels for choosing files to import and export, over the window in front.
@MainActor
enum LayoutPanels {
  static func destination(suggesting name: String) async -> URL? {
    let panel = NSSavePanel()
    panel.allowedContentTypes = [.zonewrightLayouts]
    panel.nameFieldStringValue = name
    panel.prompt = "Export"
    return await panel.isConfirmed() ? panel.url : nil
  }

  static func files() async -> [URL] {
    let panel = NSOpenPanel()
    // Other apps export plain JSON.
    panel.allowedContentTypes = [.zonewrightLayouts, .json]
    panel.message = SharingText.chooseFiles
    panel.allowsMultipleSelection = true
    panel.prompt = "Import"
    return await panel.isConfirmed() ? panel.urls : []
  }
}
