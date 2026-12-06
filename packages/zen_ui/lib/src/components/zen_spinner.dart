import 'package:material_ui/material_ui.dart';

import '../theme/zen_theme.dart';

/// An ink spinner, for a screen that is still loading its own data. Center
/// it in the screen's body.
class ZenSpinner extends StatelessWidget {
  /// Creates a spinner.
  const ZenSpinner({super.key});

  @override
  Widget build(BuildContext context) {
    return CircularProgressIndicator(color: ZenTheme.of(context).colors.ink);
  }
}

/// A full lavender screen with a [ZenSpinner], while the app's own data
/// loads at start. For a single screen that loads, use a centred
/// [ZenSpinner] in its body instead.
class ZenLoadingScreen extends StatelessWidget {
  /// Creates a loading screen.
  const ZenLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZenTheme.of(context).colors.canvas,
      body: const Center(child: ZenSpinner()),
    );
  }
}
