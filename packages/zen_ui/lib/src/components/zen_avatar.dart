import 'package:material_ui/material_ui.dart';

import 'zen_pressable.dart';
import 'zen_ringed_circle.dart';
import 'zen_selected_badge.dart';

/// The user's avatar: an image inside the signature ring.
///
/// On its own it's a picture. In a picker, give it [onTap]: then the whole
/// square it occupies is tappable, it's announced as a button with
/// [semanticLabel] and its selected state, and a [ZenSelectedBadge] appears
/// at its bottom right while [selected].
class ZenAvatar extends StatelessWidget {
  /// Creates an avatar of diameter [size].
  const ZenAvatar({
    required this.size,
    required this.image,
    this.selected = false,
    this.onTap,
    this.semanticLabel,
    this.enabled = true,
    super.key,
  });

  /// The diameter.
  final double size;

  /// The avatar picture, shown whole (`BoxFit.contain`).
  final ImageProvider image;

  /// Whether this is the chosen avatar in a picker.
  final bool selected;

  /// Called when the avatar is tapped. Makes it a button.
  final VoidCallback? onTap;

  /// What a screen reader announces, such as the avatar's name.
  final String? semanticLabel;

  /// In a picker: whether it can be chosen. When false, it's drawn at 40%
  /// opacity and doesn't react.
  final bool enabled;

  Widget _content({bool pressed = false, bool focused = false}) {
    final avatar = ZenRingedCircle(
      size: size,
      image: image,
      pressed: pressed,
      focused: focused,
    );
    if (!selected) {
      return avatar;
    }
    return SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          avatar,
          Align(
            alignment: Alignment.bottomRight,
            child: ZenSelectedBadge(size: size / 4),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (onTap == null) {
      return semanticLabel == null
          ? _content()
          : Semantics(image: true, label: semanticLabel, child: _content());
    }
    return ZenPressable(
      onTap: onTap,
      enabled: enabled,
      selected: selected,
      semanticLabel: semanticLabel,
      excludeSemantics: true,
      builder: (context, states) =>
          _content(pressed: states.pressed, focused: states.focused),
    );
  }
}
