import 'package:meditate_app/data/services/shared_prefs_service.dart';

/// Keeps the values in a map, and can fail every read, the reads of
/// [failingKeys], or every write.
class FakeSharedPrefsService implements SharedPrefsService {
  final Map<String, Object> values;
  final bool failReads;
  final Set<String> failingKeys;

  /// When true, every write throws and stores nothing. It can change during
  /// a test.
  bool failWrites;

  FakeSharedPrefsService({
    Map<String, Object>? values,
    this.failReads = false,
    this.failingKeys = const {},
    this.failWrites = false,
  }) : values = values ?? {};

  @override
  Future<String> getString(String key) async {
    _checkRead(key);
    return values[key] as String? ?? '';
  }

  @override
  Future<int> getInt(String key) async {
    _checkRead(key);
    return values[key] as int? ?? 0;
  }

  @override
  Future<void> setString(String key, String value) async {
    _checkWrite();
    values[key] = value;
  }

  @override
  Future<void> setInt(String key, int value) async {
    _checkWrite();
    values[key] = value;
  }

  void _checkWrite() {
    if (failWrites) {
      throw Exception('write failed');
    }
  }

  void _checkRead(String key) {
    if (failReads || failingKeys.contains(key)) {
      throw Exception('read failed');
    }
  }
}
