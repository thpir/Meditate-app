import 'package:material_ui/material_ui.dart';

import '../foundation/zen_spacing.dart';
import '../theme/zen_theme.dart';

/// A dialog that asks the user to confirm an action that can't be undone,
/// such as leaving a meditation session.
///
/// It is the Material dialog as `ZenTheme.materialTheme()` styles it: the
/// menu surface (white) with `ZenRadii.menu` and a 1 px canvas border, flat,
/// at most `ZenSizes.maxContentWidth` wide. The [title] is in the `heading`
/// role and the [message] in `body`, above two ink text buttons in the
/// `control` role: [cancelLabel], then [confirmLabel].
///
/// Open it with [ZenConfirmDialog.show], which returns whether the user
/// confirmed. Tapping beside the dialog or going back cancels. A screen
/// reader announces the [title] as the name of the dialog, on every
/// platform.
class ZenConfirmDialog extends StatelessWidget {
  /// Creates a confirmation dialog. It closes its route with `true` from the
  /// confirm action and `false` from the cancel action.
  const ZenConfirmDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    super.key,
  });

  /// The question, in sentence case, such as "Leave this session?".
  final String title;

  /// What happens when the user confirms, in one or two plain sentences.
  final String message;

  /// The label of the action that confirms, such as "Leave".
  final String confirmLabel;

  /// The label of the action that cancels, such as "Keep meditating".
  final String cancelLabel;

  /// Shows a [ZenConfirmDialog] and returns whether the user confirmed:
  /// `false` when they cancelled, tapped beside it or went back.
  ///
  /// Pass `useRootNavigator: false` in a Widgetbook use case.
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    required String cancelLabel,
    bool useRootNavigator = true,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: useRootNavigator,
      builder:
          (_) => ZenConfirmDialog(
            title: title,
            message: message,
            confirmLabel: confirmLabel,
            cancelLabel: cancelLabel,
          ),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final zen = ZenTheme.of(context);
    final buttonStyle = TextButton.styleFrom(
      foregroundColor: zen.colors.ink,
      textStyle: zen.typography.control,
    );
    return AlertDialog(
      // Named after its title, instead of Android's generic "Alert".
      semanticLabel: title,
      titlePadding: const EdgeInsets.fromLTRB(
        ZenSpacing.s24,
        ZenSpacing.s24,
        ZenSpacing.s24,
        0,
      ),
      contentPadding: const EdgeInsets.fromLTRB(
        ZenSpacing.s24,
        ZenSpacing.s8,
        ZenSpacing.s24,
        ZenSpacing.s24,
      ),
      title: Text(title),
      content: Text(message),
      // When the labels don't fit side by side, cancel stays on top.
      actionsOverflowDirection: VerticalDirection.down,
      actions: [
        TextButton(
          style: buttonStyle,
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(cancelLabel),
        ),
        TextButton(
          style: buttonStyle,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    );
  }
}
