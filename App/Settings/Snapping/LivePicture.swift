import Arranging
import Library
import SwiftUI
import ZoneModel

/// A small desktop on which a window is dragged into the zones with the chosen keys, drawn with the
/// real overlay. It follows the settings below it.
struct LivePicture: View {
  /// The width of the display it stands for, in points. Narrow enough for a gap to be seen.
  private static let desktopWidth = 1500.0
  private static let zones = LayoutTemplate.centered.zones()

  private struct Play: Hashable {
    let demo: SnapDemo
    let reducesMotion: Bool
  }

  let arranger: Arranger
  @Binding var demo: SnapDemo

  @State private var step = SnapDemo.Step.loose
  /// Nothing more happens until something is changed.
  @State private var rests = false
  @Environment(\.accessibilityReduceMotion) private var reducesMotion

  var body: some View {
    let settings = arranger.snapSettings
    Button {
      demo.playDrag()
    } label: {
      GeometryReader { area in desktop(area.size) }
        .clipped()
        .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .accessibilityLabel("A window is dragged into zones")
    .accessibilityHint("Plays it again")
    .onChange(of: [settings.snapKey, settings.spanKey]) { demo.playDrag() }
    .onChange(of: settings.highlightOpacity) { demo.showHighlight() }
    .onChange(of: settings.spacing) { demo.showRoom() }
    .task(id: Play(demo: demo, reducesMotion: reducesMotion)) { await play() }
  }

  private func play() async {
    for beat in demo.beats(reducingMotion: reducesMotion) {
      rests = beat.seconds == 0
      withAnimation(reducesMotion ? nil : .spring(response: 0.5, dampingFraction: 0.82)) {
        step = beat.step
      }
      do { try await Task.sleep(for: .seconds(beat.seconds)) } catch { return }
    }
  }

  private func desktop(_ size: CGSize) -> some View {
    let frames = spacedFrames(in: size)
    let isDropped = step == .dropped
    let dragged = draggedFrame(in: size, frames: frames)
    return ZStack(alignment: .topLeading) {
      DrawnWallpaper()
      // The middle is clear for the dragged window, unless that one landed beside it.
      if isDropped && !demo.landing.contains(1) { DemoWindow(icon: .orange, frame: frames[1]) }
      DemoWindow(icon: .red, frame: frames[2])
      if step.holdsSnapKey {
        overlay(size, frames: frames).transition(.opacity)
      }
      DemoWindow(icon: .blue, frame: dragged, isLifted: !isDropped)
      if !isDropped { pointer(on: dragged) }
    }
    .frame(width: size.width, height: size.height, alignment: .topLeading)
    .overlay(alignment: .topLeading) {
      if !isDropped { keys }
    }
    // At the top, as the zones have their numbers at the bottom.
    .overlay(alignment: .topTrailing) {
      if rests && !isDropped && !reducesMotion { playAgain }
    }
  }

  private func overlay(_ size: CGSize, frames: [CGRect]) -> some View {
    let targets = step.targets.sorted()
    return ZoneOverlayView(
      picture: OverlayPicture(
        zones: Self.zones.enumerated().map { index, zone in
          OverlayPicture.NumberedZone(id: zone.id, number: index + 1, frame: zone.frame(in: size))
        },
        targets: Set(targets.map { Self.zones[$0].id }),
        targetFrame: targets.isEmpty ? nil : union(of: targets.map { frames[$0] })),
      arranger: arranger, largestBadge: 30)
  }

  private var keys: some View {
    let settings = arranger.snapSettings
    return HStack(spacing: 8) {
      Keycap(key: settings.snapKey, isHeld: step.holdsSnapKey)
      Keycap(key: settings.spanKey, isHeld: step.holdsSpanKey)
    }
    .padding(12)
  }

  /// On the title of the window it drags.
  private func pointer(on window: CGRect) -> some View {
    Image(systemName: "cursorarrow")
      .font(.system(size: 17, weight: .semibold))
      .foregroundStyle(.primary)
      .shadow(color: Color(nsColor: .windowBackgroundColor), radius: 1)
      .offset(x: window.midX, y: window.minY + 6)
  }

  private var playAgain: some View {
    Label("Play again", systemImage: "play.fill")
      .font(.subheadline)
      .foregroundStyle(.secondary)
      .padding(.horizontal, 9)
      .frame(height: 22)
      .background(.regularMaterial, in: .capsule)
      .padding(12)
  }

  /// Where each zone puts a window, with the gap and margin that are chosen.
  private func spacedFrames(in size: CGSize) -> [CGRect] {
    let scale = size.width / Self.desktopWidth
    guard scale > 0,
      let desktop = try? ScreenRect(
        x: 0, y: 0, width: Self.desktopWidth, height: size.height / scale)
    else { return Self.zones.map { _ in .zero } }
    let area = SpacedArea(desktop, spacing: arranger.snapSettings.spacing)
    return Self.zones.map {
      CGRect(area.frame(of: $0)).applying(CGAffineTransform(scaleX: scale, y: scale))
    }
  }

  private func draggedFrame(in size: CGSize, frames: [CGRect]) -> CGRect {
    let loose = CGSize(width: size.width * 0.2, height: size.height * 0.5)
    switch step {
    case .loose, .holding:
      return CGRect(origin: CGPoint(x: size.width * 0.06, y: size.height * 0.3), size: loose)
    case .over:
      return CGRect(origin: CGPoint(x: size.width * 0.4, y: size.height * 0.2), size: loose)
    case .spanning:
      return CGRect(origin: CGPoint(x: size.width * 0.27, y: size.height * 0.22), size: loose)
    case .dropped:
      return union(of: demo.landing.map { frames[$0] })
    }
  }

  private func union(of frames: [CGRect]) -> CGRect {
    frames.reduce(.null) { $0.union($1) }
  }
}

/// A key that is drawn down while it is held.
private struct Keycap: View {
  let key: DragKey
  let isHeld: Bool

  var body: some View {
    HStack(spacing: 5) {
      Text(key.symbol)
      // Fn has no symbol of its own.
      if key.symbol != key.title { Text(key.title) }
    }
    .font(.callout.weight(.medium))
    .padding(.horizontal, 10)
    .frame(height: 26)
    .foregroundStyle(isHeld ? AnyShapeStyle(Color.onZoneAccent) : AnyShapeStyle(.primary))
    .background(
      isHeld ? AnyShapeStyle(Color.zoneAccent) : AnyShapeStyle(.regularMaterial),
      in: .rect(cornerRadius: 7, style: .continuous)
    )
    .offset(y: isHeld ? 1 : 0)
  }
}
