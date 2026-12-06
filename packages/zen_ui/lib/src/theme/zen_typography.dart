import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'zen_colors.dart';

/// The type roles. Read them with `ZenTheme.of(context).typography`.
///
/// Every role is Nunito, Regular or Bold, in [ZenColors.ink]. A role sets
/// only size, weight, color and font, so line height and letter spacing still
/// come from the surrounding Material text style, as they always did. See
/// DESIGN.md › Typography.
@immutable
class ZenTypography {
  /// Creates the roles. Use [light] unless you're defining a new theme.
  const ZenTypography({
    required this.display,
    required this.title,
    required this.value,
    required this.heading,
    required this.control,
    required this.body,
    required this.chip,
    required this.note,
    required this.caption,
  });

  /// The font family, as the package registers it.
  static const fontFamily = 'Nunito';

  /// The package that bundles [fontFamily].
  static const fontPackage = 'zen_ui';

  static const _ink = Color(0xFF24263D);

  /// Navy text, for the light palette ([ZenColors.light]).
  static const light = ZenTypography(
    display: TextStyle(
      fontFamily: fontFamily,
      package: fontPackage,
      fontSize: 28,
      fontWeight: FontWeight.bold,
      color: _ink,
    ),
    title: TextStyle(
      fontFamily: fontFamily,
      package: fontPackage,
      fontSize: 24,
      fontWeight: FontWeight.bold,
      color: _ink,
    ),
    value: TextStyle(
      fontFamily: fontFamily,
      package: fontPackage,
      fontSize: 20,
      fontWeight: FontWeight.bold,
      color: _ink,
    ),
    heading: TextStyle(
      fontFamily: fontFamily,
      package: fontPackage,
      fontSize: 18,
      fontWeight: FontWeight.bold,
      color: _ink,
    ),
    control: TextStyle(
      fontFamily: fontFamily,
      package: fontPackage,
      fontSize: 16,
      fontWeight: FontWeight.bold,
      color: _ink,
    ),
    body: TextStyle(
      fontFamily: fontFamily,
      package: fontPackage,
      fontSize: 16,
      color: _ink,
    ),
    chip: TextStyle(
      fontFamily: fontFamily,
      package: fontPackage,
      fontSize: 14,
      fontWeight: FontWeight.bold,
      color: _ink,
    ),
    note: TextStyle(
      fontFamily: fontFamily,
      package: fontPackage,
      fontSize: 14,
      color: _ink,
    ),
    caption: TextStyle(
      fontFamily: fontFamily,
      package: fontPackage,
      fontSize: 12,
      color: _ink,
    ),
  );

  /// 28 Bold: the greeting on Home, the water amount, the session timer.
  final TextStyle display;

  /// 24 Bold: the app bar title.
  final TextStyle title;

  /// 20 Bold: a value inside a control, such as the time in a time field.
  final TextStyle value;

  /// 18 Bold: section labels, the hint under a toggle.
  final TextStyle heading;

  /// 16 Bold: text in a text field or dropdown, the session duration.
  final TextStyle control;

  /// 16 Regular: running text.
  final TextStyle body;

  /// 14 Bold: the label of a chip.
  final TextStyle chip;

  /// 14 Regular: secondary explanations.
  final TextStyle note;

  /// 12 Regular: a small label above a value.
  final TextStyle caption;

  /// The roles in this order, for catalogues.
  List<(String, TextStyle)> get roles => [
    ('display', display),
    ('title', title),
    ('value', value),
    ('heading', heading),
    ('control', control),
    ('body', body),
    ('chip', chip),
    ('note', note),
    ('caption', caption),
  ];

  /// A copy with every role in [color].
  ZenTypography withColor(Color color) => ZenTypography(
    display: display.copyWith(color: color),
    title: title.copyWith(color: color),
    value: value.copyWith(color: color),
    heading: heading.copyWith(color: color),
    control: control.copyWith(color: color),
    body: body.copyWith(color: color),
    chip: chip.copyWith(color: color),
    note: note.copyWith(color: color),
    caption: caption.copyWith(color: color),
  );

  /// Interpolates between [a] and [b], for theme animations.
  factory ZenTypography.lerp(ZenTypography a, ZenTypography b, double t) =>
      ZenTypography(
        display: TextStyle.lerp(a.display, b.display, t)!,
        title: TextStyle.lerp(a.title, b.title, t)!,
        value: TextStyle.lerp(a.value, b.value, t)!,
        heading: TextStyle.lerp(a.heading, b.heading, t)!,
        control: TextStyle.lerp(a.control, b.control, t)!,
        body: TextStyle.lerp(a.body, b.body, t)!,
        chip: TextStyle.lerp(a.chip, b.chip, t)!,
        note: TextStyle.lerp(a.note, b.note, t)!,
        caption: TextStyle.lerp(a.caption, b.caption, t)!,
      );

  @override
  bool operator ==(Object other) =>
      other is ZenTypography &&
      other.display == display &&
      other.title == title &&
      other.value == value &&
      other.heading == heading &&
      other.control == control &&
      other.body == body &&
      other.chip == chip &&
      other.note == note &&
      other.caption == caption;

  @override
  int get hashCode => Object.hash(
    display,
    title,
    value,
    heading,
    control,
    body,
    chip,
    note,
    caption,
  );
}
