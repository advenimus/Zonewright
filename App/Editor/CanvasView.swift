import SwiftUI
import ZoneModel

/// The layout drawn in the shape of a display, to be edited with the pointer and the keyboard.
struct CanvasView: View {
  let model: EditorModel
  /// Runs on Escape when there is nothing on the canvas to let go of.
  let leave: () -> Void
  @FocusState private var isFocused: Bool
  /// Whether the keyboard brought the focus here, and so needs to see where it is.
  @State private var showsFocus = false

  var body: some View {
    GeometryReader { space in
      let size = fitted(into: space.size)
      CanvasSurface(model: model, size: size, showsFocus: isFocused && showsFocus)
        .frame(width: size.width, height: size.height)
        .contentShape(.rect.inset(by: -6))
        .gesture(drag(on: size))
        .focusable()
        .focused($isFocused)
        .focusEffectDisabled()
        .onChange(of: isFocused) { showsFocus = NSApp.currentEvent?.isTab == true }
        .onKeyPress(phases: [.down, .repeat], action: handle)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Layout canvas")
        .accessibilityHint("Press a number to select a zone, then the arrow keys to move it.")
        .position(x: space.size.width / 2, y: space.size.height / 2)
    }
    // A default focus is only for the start of a window, and this comes and goes in it.
    .task { isFocused = true }
  }

  /// The largest rectangle of the canvas's shape that fits.
  private func fitted(into space: CGSize) -> CGSize {
    let shape = model.canvas
    let scale = max(min(space.width / shape.width, space.height / shape.height), 0)
    return CGSize(width: shape.width * scale, height: shape.height * scale)
  }

  private func drag(on size: CGSize) -> some Gesture {
    DragGesture(minimumDistance: 0)
      .onChanged { value in
        isFocused = true
        model.dragChanged(from: value.startLocation, to: value.location, on: size)
      }
      .onEnded { _ in model.dragEnded() }
  }

  /// The key that selects a zone. With none selected, an arrow key starts at the first.
  private func selection(for press: KeyPress) -> ZoneSelection? {
    guard press.modifiers.isDisjoint(with: [.command, .control, .option]) else { return nil }
    if let number = Int(press.characters) { return .number(number) }
    if press.characters == "]" { return .next }
    if press.characters == "[" { return .previous }
    let arrows: Set<KeyEquivalent> = [.leftArrow, .rightArrow, .upArrow, .downArrow]
    return model.selectedZone == nil && arrows.contains(press.key) ? .next : nil
  }

  private func handle(_ press: KeyPress) -> KeyPress.Result {
    if press.key == .escape {
      if model.drag != nil {
        model.cancelDrag()
      } else if model.selection != nil {
        model.selection = nil
      } else {
        leave()
      }
      return .handled
    }
    if let selection = selection(for: press) {
      model.select(selection)
      return .handled
    }
    guard model.selectedZone != nil else { return .ignored }
    // The key above Return types a delete character, which `KeyEquivalent.delete` is not.
    if press.key == .delete || press.key == .deleteForward || press.characters == "\u{7F}" {
      model.delete()
      return .handled
    }
    let arrows: [KeyEquivalent: ZoneEdges] = [
      .leftArrow: .left, .rightArrow: .right, .upArrow: .top, .downArrow: .bottom,
    ]
    guard let toward = arrows[press.key] else { return .ignored }
    let nudge = Nudge(
      toward: toward, shift: press.modifiers.contains(.shift),
      command: press.modifiers.contains(.command), option: press.modifiers.contains(.option))
    model.nudge(nudge, isRepeat: press.phase == .repeat)
    return .handled
  }
}

extension NSEvent {
  fileprivate var isTab: Bool {
    type == .keyDown && specialKey.map { [.tab, .backTab].contains($0) } == true
  }
}
