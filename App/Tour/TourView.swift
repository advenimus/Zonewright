import Arranging
import SwiftUI
import ZoneModel

struct TourView: View {
  let arranger: Arranger
  let keys: ShortcutKeys
  let close: () -> Void

  @State private var step = TourStep.drag

  var body: some View {
    VStack(spacing: 18) {
      TourPicture(step: step, arranger: arranger, facts: facts)
      VStack(spacing: 8) {
        Text(step.title)
          .font(.title2.bold())
          .accessibilityAddTraits(.isHeader)
        Text(facts.text(of: step))
          .foregroundStyle(.secondary)
          // Room for the longest, so that the buttons stay put.
          .frame(height: 56, alignment: .top)
      }
      .multilineTextAlignment(.center)
      buttons
    }
    .padding(.horizontal, 35)
    .padding(.top, 40)
    .padding(.bottom, 24)
    .frame(width: 480)
    // Focus stays on the button, so VoiceOver is told what the step now says.
    .onChange(of: step) {
      AccessibilityNotification.Announcement("\(step.title). \(facts.text(of: step))").post()
    }
  }

  private var facts: TourFacts {
    TourFacts(
      snapKey: arranger.snapSettings.snapKey.title, spanKey: arranger.snapSettings.spanKey.title,
      zoneOne: keys.board.state(of: ShortcutName.moveToZone(1)),
      offersGreenButton: arranger.offersZonesOnGreenButton)
  }

  private var buttons: some View {
    HStack {
      Button("Skip", action: close)
        .keyboardShortcut(.cancelAction)
        // Kept in place on the last step, so that Escape still closes the tour there.
        .opacity(next == nil ? 0 : 1)
        .allowsHitTesting(next != nil)
        .accessibilityHidden(next == nil)
      Spacer()
      Text("\(step.rawValue + 1) of \(TourStep.allCases.count)")
        .font(.callout)
        .foregroundStyle(.secondary)
        .monospacedDigit()
      Spacer()
      Button("Back") {
        if let previous = TourStep(rawValue: step.rawValue - 1) { step = previous }
      }
      .disabled(step == .drag)
      Button(next == nil ? "Done" : "Next") {
        if let next { step = next } else { close() }
      }
      .buttonStyle(.borderedProminent)
      .keyboardShortcut(.defaultAction)
    }
    .controlSize(.large)
  }

  private var next: TourStep? { TourStep(rawValue: step.rawValue + 1) }
}
