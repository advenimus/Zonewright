import Arranging
import DesktopKit
import ZoneModel

/// What is said about Spaces.
@MainActor
enum SpacesText {
  static let explanation = """
    A Space with a layout of its own uses it in every display profile. Full-screen windows have no \
    layout.
    """

  /// One notice for each Space whose own layout is no longer there.
  static func lostLayouts(in arranger: Arranger) -> [String] {
    arranger.displays.flatMap { display in
      arranger.spaces(of: display)
        .filter { arranger.library.hasLostLayout(of: $0, on: display.id) }
        .map { space in
          LayoutsText.lostLayout(
            of: arranger.name(of: space, on: display),
            nowUsing: arranger.library.layout(for: display.id).name)
        }
    }
  }
}
