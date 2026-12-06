import 'package:material_ui/material_ui.dart';

import '../foundation/zen_opacity.dart';

/// The interaction states [ZenPressable] passes to its builder.
///
/// - `pressed`: a finger is down on the control.
/// - `focused`: the control has keyboard focus, shown only while the user
///   works with a keyboard or switch access, never after a touch.
typedef ZenPressStates = ({bool pressed, bool focused});

/// Builds a control for its current [ZenPressStates].
typedef ZenPressableBuilder = Widget Function(
  BuildContext context,
  ZenPressStates states,
);

/// Makes a Zen control tappable: the building block behind every ringed
/// control, together with [ZenRingedCircle] and [ZenRingedPill].
///
/// It handles, in one place:
/// - **Tapping:** the whole area of the built widget reacts, not only its
///   painted parts.
/// - **Pressed and focus:** it rebuilds with [ZenPressStates], which the
///   control passes on to its ringed circle or pill to draw them.
/// - **Keyboard and switch access:** the control can take focus, and Enter
///   or Space activates it.
/// - **Disabled:** when not [enabled], the control is drawn at
///   [ZenOpacity.disabled], ignores taps and focus, and is announced as
///   disabled.
/// - **Semantics:** a button with [semanticLabel] and its [selected] or
///   [toggled] state.
///
/// ```dart
/// ZenPressable(
///   onTap: onTap,
///   semanticLabel: 'Add 200 ml',
///   excludeSemantics: true,
///   builder: (context, states) => ZenRingedCircle(
///     size: 80,
///     pressed: states.pressed,
///     focused: states.focused,
///     child: const Icon(Icons.add_rounded),
///   ),
/// )
/// ```
class ZenPressable extends StatefulWidget {
  /// Creates a tappable control built by [builder].
  const ZenPressable({
    required this.builder,
    this.onTap,
    this.enabled = true,
    this.semanticLabel,
    this.selected,
    this.toggled,
    this.excludeSemantics = false,
    super.key,
  });

  /// Builds the control for its current states.
  final ZenPressableBuilder builder;

  /// Called when the control is tapped, or activated with the keyboard.
  final VoidCallback? onTap;

  /// Whether the control can be used. When false, it is drawn at
  /// [ZenOpacity.disabled] and doesn't react.
  final bool enabled;

  /// What a screen reader announces. Leave it out to read the text inside.
  final String? semanticLabel;

  /// For a choice: whether it is the chosen one.
  final bool? selected;

  /// For a switch: whether it is on.
  final bool? toggled;

  /// Whether to read only [semanticLabel], and not the texts inside, for a
  /// control whose content has several parts.
  final bool excludeSemantics;

  @override
  State<ZenPressable> createState() => _ZenPressableState();
}

class _ZenPressableState extends State<ZenPressable> {
  var _pressed = false;
  var _focused = false;

  bool get _interactive => widget.enabled && widget.onTap != null;

  void _setPressed(bool pressed) {
    if (_pressed != pressed) {
      setState(() => _pressed = pressed);
    }
  }

  void _setFocused(bool focused) {
    if (_focused != focused) {
      setState(() => _focused = focused);
    }
  }

  void _activate() => widget.onTap?.call();

  @override
  Widget build(BuildContext context) {
    final interactive = _interactive;
    Widget result = widget.builder(context, (
      pressed: interactive && _pressed,
      focused: interactive && _focused,
    ));
    result = FocusableActionDetector(
      enabled: interactive,
      mouseCursor: interactive ? SystemMouseCursors.click : MouseCursor.defer,
      onShowFocusHighlight: _setFocused,
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _activate();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: interactive ? _activate : null,
        onTapDown: interactive ? (_) => _setPressed(true) : null,
        onTapUp: interactive ? (_) => _setPressed(false) : null,
        onTapCancel: interactive ? () => _setPressed(false) : null,
        child: result,
      ),
    );
    if (!widget.enabled) {
      result = Opacity(opacity: ZenOpacity.disabled, child: result);
    }
    // One node: the label, state and actions of the control, and the focus
    // of its focus detector.
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: widget.enabled,
        selected: widget.selected,
        toggled: widget.toggled,
        label: widget.semanticLabel,
        excludeSemantics: widget.excludeSemantics,
        onTap: interactive ? _activate : null,
        child: result,
      ),
    );
  }
}
