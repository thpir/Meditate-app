import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// The color palette, by role. Read it with `ZenTheme.of(context).colors`.
///
/// Text and icons are [ink], or [onInk] on an [ink] fill. See DESIGN.md ›
/// Color for what each role is used for.
@immutable
class ZenColors {
  /// Creates a palette. Use [light] unless you're defining a new theme.
  const ZenColors({
    required this.canvas,
    required this.frame,
    required this.highlight,
    required this.ink,
    required this.accent,
    required this.menuSurface,
    required this.attention,
    required this.attentionSurface,
  });

  /// The app's light palette.
  static const light = ZenColors(
    canvas: Color(0xFFADB2D4),
    frame: Color(0xFFD5E5D5),
    highlight: Color(0xFFEEF1DA),
    ink: Color(0xFF24263D),
    accent: Color(0xFFC7D9DD),
    menuSurface: Color(0xFFFFFFFF),
    attention: Color(0xFF93000A),
    attentionSurface: Color(0xFFFFDAD6),
  );

  /// Lavender: the background of every screen and app bar, the thin inner
  /// border of rings and pills, and the dark end of the gradient.
  final Color canvas;

  /// Light green: the outer ring of circles and pills, and the middle of the
  /// gradient.
  final Color frame;

  /// Cream: the light start of the gradient, and text and icons on [ink].
  final Color highlight;

  /// Navy: all text and icons, the fill of a selected or active control,
  /// progress indicators and snack bars.
  final Color ink;

  /// Blue-grey: only the wave crest of the water illustration.
  final Color accent;

  /// White: the surface of menus and dropdown lists.
  final Color menuSurface;

  /// Red: small markers only, such as the dot of a `ZenBadge`.
  final Color attention;

  /// Light red: the background of something that needs attention.
  final Color attentionSurface;

  /// Text and icons on an [ink] fill (selected or active controls).
  Color get onInk => highlight;

  /// The gradient inside a ringed circle, from top left to bottom right.
  LinearGradient get circleGradient => LinearGradient(
    colors: [highlight, frame, canvas],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// The gradient inside a ringed pill. It stays light longer than
  /// [circleGradient], because a pill is wide.
  LinearGradient get pillGradient => LinearGradient(
    colors: [highlight, highlight, frame, frame, canvas],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// A copy with the given roles replaced.
  ZenColors copyWith({
    Color? canvas,
    Color? frame,
    Color? highlight,
    Color? ink,
    Color? accent,
    Color? menuSurface,
    Color? attention,
    Color? attentionSurface,
  }) => ZenColors(
    canvas: canvas ?? this.canvas,
    frame: frame ?? this.frame,
    highlight: highlight ?? this.highlight,
    ink: ink ?? this.ink,
    accent: accent ?? this.accent,
    menuSurface: menuSurface ?? this.menuSurface,
    attention: attention ?? this.attention,
    attentionSurface: attentionSurface ?? this.attentionSurface,
  );

  /// Interpolates between [a] and [b], for theme animations.
  factory ZenColors.lerp(ZenColors a, ZenColors b, double t) => ZenColors(
    canvas: Color.lerp(a.canvas, b.canvas, t)!,
    frame: Color.lerp(a.frame, b.frame, t)!,
    highlight: Color.lerp(a.highlight, b.highlight, t)!,
    ink: Color.lerp(a.ink, b.ink, t)!,
    accent: Color.lerp(a.accent, b.accent, t)!,
    menuSurface: Color.lerp(a.menuSurface, b.menuSurface, t)!,
    attention: Color.lerp(a.attention, b.attention, t)!,
    attentionSurface: Color.lerp(a.attentionSurface, b.attentionSurface, t)!,
  );

  @override
  bool operator ==(Object other) =>
      other is ZenColors &&
      other.canvas == canvas &&
      other.frame == frame &&
      other.highlight == highlight &&
      other.ink == ink &&
      other.accent == accent &&
      other.menuSurface == menuSurface &&
      other.attention == attention &&
      other.attentionSurface == attentionSurface;

  @override
  int get hashCode => Object.hash(
    canvas,
    frame,
    highlight,
    ink,
    accent,
    menuSurface,
    attention,
    attentionSurface,
  );
}
