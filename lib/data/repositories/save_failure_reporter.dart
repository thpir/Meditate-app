import 'dart:async';

import 'package:flutter/foundation.dart';

/// Lets a repository report that saving a change failed, so the app can tell
/// the user (see `SaveFailureMessenger` in `main.dart`).
///
/// The change still applies in memory: only the stored copy is missing, so
/// it is lost when the app closes. Report only saves the user caused, such
/// as a changed setting or a recorded session, not the repository's own
/// bookkeeping.
mixin SaveFailureReporter on ChangeNotifier {
  final _saveFailures = StreamController<void>.broadcast();

  /// An event for every change the user made that couldn't be saved.
  Stream<void> get saveFailures => _saveFailures.stream;

  /// Reports a change that couldn't be saved. The caller logs the error.
  @protected
  void reportSaveFailure() {
    if (!_saveFailures.isClosed) {
      _saveFailures.add(null);
    }
  }

  @override
  void dispose() {
    // Not awaited: nothing has to wait for the listeners to finish.
    unawaited(_saveFailures.close());
    super.dispose();
  }
}
