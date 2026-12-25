import AppKit
import SwiftUI

extension View {
  /// Lets the keyboard come here as one stop, without the box macOS draws around all of it, also
  /// after a click. `showsRing` tells when to mark the chosen item instead.
  func keyboardFocusable(_ isFocusable: Bool = true, showsRing: Binding<Bool>) -> some View {
    modifier(KeyboardStop(isFocusable: isFocusable, showsRing: showsRing))
  }

  /// Marks the item that the keyboard is at.
  func keyboardRing(_ isShown: Bool, on shape: RoundedRectangle) -> some View {
    overlay {
      if isShown {
        shape.inset(by: -4)
          .stroke(Color(nsColor: .keyboardFocusIndicatorColor), lineWidth: 3)
          .allowsHitTesting(false)
      }
    }
  }
}

private struct KeyboardStop: ViewModifier {
  let isFocusable: Bool
  @Binding var showsRing: Bool

  @FocusState private var isFocused: Bool

  func body(content: Content) -> some View {
    content
      .focusable(isFocusable)
      .focused($isFocused)
      .focusEffectDisabled()
      .onChange(of: isFocused) {
        let cause = NSApp.currentEvent?.type
        showsRing = isFocused && (cause == .keyDown || cause == .keyUp)
      }
  }
}
