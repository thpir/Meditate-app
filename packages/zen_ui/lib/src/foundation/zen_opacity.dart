/// The only opacities: ink tints and the disabled state. Don't add others.
/// See DESIGN.md › Color.
abstract final class ZenOpacity {
  /// Hint text: ink at 70%, at least 4.5:1 on the light end of a pill.
  static const hint = 0.7;

  /// A disabled control: the whole control at 40%.
  static const disabled = 0.4;

  /// The ink overlay on the inner shape of a pressed control.
  static const pressedOverlay = 0.1;
}
