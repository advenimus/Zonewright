import Arranging
import Library
import SwiftUI

/// The ways to snap without the snap key, and the keys that drag a window from anywhere.
struct SnapWaysPart: View {
  /// What the switch turns on. The picker under it offers the others.
  private static let usualChord = DragChord.controlOption

  @Bindable var arranger: Arranger

  var body: some View {
    PagePart("More ways to snap") {
      HStack(alignment: .top, spacing: 12) {
        PictureCard(
          row: .edges,
          text:
            "Drag to a side for half the display, to a corner for a quarter, to the top to fill it. No key needed.",
          isOn: $arranger.snapSettings.snapsAtEdges
        ) {
          EdgesPicture()
        }
        PictureCard(
          row: .greenButton,
          text:
            "Rest the pointer on a window's green button to pick a zone. A click on the button still works as usual.",
          isOn: $arranger.offersZonesOnGreenButton
        ) {
          GreenButtonCardPicture()
        }
        PictureCard(
          row: .dragAnywhere,
          text:
            "Hold these keys and drag any part of a window to move it. A click with them held still works as usual.",
          isOn: dragsFromAnywhere
        ) {
          DragAnywherePicture()
        } more: {
          if arranger.dragChord != nil { chordPicker }
        }
      }
      // As tall as the tallest of them.
      .fixedSize(horizontal: false, vertical: true)
    }
  }

  private var dragsFromAnywhere: Binding<Bool> {
    Binding {
      arranger.dragChord != nil
    } set: {
      arranger.dragChord = $0 ? Self.usualChord : nil
    }
  }

  private var chordPicker: some View {
    Picker("Keys to drag from anywhere", selection: $arranger.dragChord) {
      ForEach(DragChord.allCases, id: \.self) { Text($0.title).tag(DragChord?.some($0)) }
    }
    .labelsHidden()
    .fixedSize()
    .padding(.top, 2)
  }
}

extension DragChord {
  fileprivate var title: String {
    switch self {
    case .function: "Fn"
    case .controlOption: "Control Option"
    case .controlCommand: "Control Command"
    case .optionCommand: "Option Command"
    }
  }
}
