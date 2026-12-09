// ignore_for_file: constant_identifier_names

import 'package:meditate_app/data/services/logging_service.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// One recorded meditation session, as stored in the database.
typedef MeditationSessionRow =
    ({DateTime startedAt, Duration duration, Duration plannedDuration});

/// The water intake of one day, as stored in the database: the date as
/// `yyyy-MM-dd` and the total in ml.
typedef WaterIntakeDayRow = ({String date, int intakeMl});

/// Wraps `sqflite`: the app's SQLite database, `meditate.db`.
///
/// Holds the schema and the table and column names. Every call logs its
/// errors and rethrows them, so the repository can fall back. The database is
/// opened on first use.
class DatabaseService {
  static const DATABASE_NAME = 'meditate.db';

  /// 1: `meditation_sessions`. 2: adds `water_intake_days`.
  static const DATABASE_VERSION = 2;

  static const MEDITATION_SESSIONS_TABLE = 'meditation_sessions';
  static const ID_COLUMN = 'id';

  /// The local date and time the session started, as an ISO-8601 string
  /// without a time zone (`2026-12-06T08:30:00.000`). Strings in this format
  /// sort in time order, so a date range is a string comparison.
  static const STARTED_AT_COLUMN = 'started_at';

  /// The time the session ran, in seconds, without the time it was paused.
  static const DURATION_SECONDS_COLUMN = 'duration_seconds';

  /// The duration the user chose for the session, in seconds.
  static const PLANNED_SECONDS_COLUMN = 'planned_seconds';

  static const WATER_INTAKE_DAYS_TABLE = 'water_intake_days';

  /// The local date, as `yyyy-MM-dd` (the format of
  /// `WaterIntakeRepository.dateKey`): one row per day. Strings in this
  /// format sort in date order, so a date range is a string comparison.
  static const DATE_COLUMN = 'date';

  /// The water drunk on that day, in ml.
  static const INTAKE_ML_COLUMN = 'intake_ml';

  final _loggingService = LoggingService();
  Future<Database>? _database;

  Future<Database> get _db => _database ??= _open();

  Future<Database> _open() async {
    _loggingService.i('Opening the database $DATABASE_NAME');
    return openDatabase(
      join(await getDatabasesPath(), DATABASE_NAME),
      version: DATABASE_VERSION,
      onCreate: (db, version) async {
        _loggingService.i('Creating the database tables');
        await db.execute(
          'CREATE TABLE $MEDITATION_SESSIONS_TABLE ('
          '$ID_COLUMN INTEGER PRIMARY KEY AUTOINCREMENT, '
          '$STARTED_AT_COLUMN TEXT NOT NULL, '
          '$DURATION_SECONDS_COLUMN INTEGER NOT NULL, '
          '$PLANNED_SECONDS_COLUMN INTEGER NOT NULL)',
        );
        await _createWaterIntakeDays(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        _loggingService.i(
          'Upgrading the database from version $oldVersion to $newVersion',
        );
        if (oldVersion < 2) {
          await _createWaterIntakeDays(db);
        }
      },
    );
  }

  static Future<void> _createWaterIntakeDays(Database db) => db.execute(
    'CREATE TABLE $WATER_INTAKE_DAYS_TABLE ('
    '$DATE_COLUMN TEXT PRIMARY KEY, '
    '$INTAKE_ML_COLUMN INTEGER NOT NULL)',
  );

  /// Stores one meditation session.
  Future<void> insertMeditationSession({
    required DateTime startedAt,
    required Duration duration,
    required Duration plannedDuration,
  }) async {
    try {
      _loggingService.i(
        'Saving a meditation session of ${duration.inSeconds} s '
        'started at $startedAt',
      );
      final db = await _db;
      await db.insert(MEDITATION_SESSIONS_TABLE, {
        STARTED_AT_COLUMN: _timestamp(startedAt),
        DURATION_SECONDS_COLUMN: duration.inSeconds,
        PLANNED_SECONDS_COLUMN: plannedDuration.inSeconds,
      });
    } catch (e) {
      _loggingService.e('Error saving a meditation session: $e');
      rethrow;
    }
  }

  /// The sessions that started from [from] (included) until [to] (excluded),
  /// oldest first.
  Future<List<MeditationSessionRow>> meditationSessionsBetween(
    DateTime from,
    DateTime to,
  ) async {
    try {
      _loggingService.i('Reading the meditation sessions from $from to $to');
      final db = await _db;
      final rows = await db.query(
        MEDITATION_SESSIONS_TABLE,
        where: '$STARTED_AT_COLUMN >= ? AND $STARTED_AT_COLUMN < ?',
        whereArgs: [_timestamp(from), _timestamp(to)],
        orderBy: STARTED_AT_COLUMN,
      );
      return [
        for (final row in rows)
          (
            startedAt: DateTime.parse(row[STARTED_AT_COLUMN]! as String),
            duration: Duration(seconds: row[DURATION_SECONDS_COLUMN]! as int),
            plannedDuration: Duration(
              seconds: row[PLANNED_SECONDS_COLUMN]! as int,
            ),
          ),
      ];
    } catch (e) {
      _loggingService.e('Error reading the meditation sessions: $e');
      rethrow;
    }
  }

  /// When the oldest stored session started, or null when there is none.
  Future<DateTime?> firstMeditationSessionStart() async {
    try {
      _loggingService.i('Reading the start of the first meditation session');
      final db = await _db;
      final rows = await db.rawQuery(
        'SELECT MIN($STARTED_AT_COLUMN) AS first '
        'FROM $MEDITATION_SESSIONS_TABLE',
      );
      final first = rows.isEmpty ? null : rows.first['first'] as String?;
      return first == null ? null : DateTime.parse(first);
    } catch (e) {
      _loggingService.e('Error reading the first meditation session: $e');
      rethrow;
    }
  }

  /// Stores [intakeMl] as the water intake of [date] (`yyyy-MM-dd`),
  /// replacing what that day had.
  Future<void> saveWaterIntakeDay({
    required String date,
    required int intakeMl,
  }) async {
    try {
      _loggingService.d('Saving the water intake of $date: $intakeMl ml');
      final db = await _db;
      await db.insert(WATER_INTAKE_DAYS_TABLE, {
        DATE_COLUMN: date,
        INTAKE_ML_COLUMN: intakeMl,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
      _loggingService.e('Error saving the water intake of $date: $e');
      rethrow;
    }
  }

  /// The stored days from [from] (included) until [to] (excluded), both
  /// `yyyy-MM-dd`, oldest first.
  Future<List<WaterIntakeDayRow>> waterIntakeDaysBetween(
    String from,
    String to,
  ) async {
    try {
      _loggingService.i('Reading the water intake from $from to $to');
      final db = await _db;
      final rows = await db.query(
        WATER_INTAKE_DAYS_TABLE,
        where: '$DATE_COLUMN >= ? AND $DATE_COLUMN < ?',
        whereArgs: [from, to],
        orderBy: DATE_COLUMN,
      );
      return [
        for (final row in rows)
          (
            date: row[DATE_COLUMN]! as String,
            intakeMl: row[INTAKE_ML_COLUMN]! as int,
          ),
      ];
    } catch (e) {
      _loggingService.e('Error reading the water intake: $e');
      rethrow;
    }
  }

  /// The oldest stored day with water (`yyyy-MM-dd`), or null when there is
  /// none.
  Future<String?> firstWaterIntakeDay() async {
    try {
      _loggingService.i('Reading the first day with water');
      final db = await _db;
      final rows = await db.rawQuery(
        'SELECT MIN($DATE_COLUMN) AS first '
        'FROM $WATER_INTAKE_DAYS_TABLE WHERE $INTAKE_ML_COLUMN > 0',
      );
      return rows.isEmpty ? null : rows.first['first'] as String?;
    } catch (e) {
      _loggingService.e('Error reading the first day with water: $e');
      rethrow;
    }
  }

  /// [time] in the format of [STARTED_AT_COLUMN]: local, without a time zone.
  static String _timestamp(DateTime time) => time.toLocal().toIso8601String();
}
