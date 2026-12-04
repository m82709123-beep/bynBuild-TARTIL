import 'package:sqflite/sqflite.dart';

class LocalStore {
  LocalStore._(this._db);

  final Database _db;

  static Future<LocalStore> open() async {
    final base = await getDatabasesPath();
    final db = await openDatabase(
      '$base/tartil_local.db',
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE marks (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            surah INTEGER NOT NULL,
            ayah INTEGER NOT NULL,
            kind TEXT NOT NULL,
            created_at TEXT NOT NULL,
            UNIQUE(surah, ayah, kind)
          )
        ''');
        await db.execute('''
          CREATE TABLE daily_activity (
            day TEXT PRIMARY KEY,
            verses INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await db.execute('''
          CREATE TABLE activity_verses (
            day TEXT NOT NULL,
            surah INTEGER NOT NULL,
            ayah INTEGER NOT NULL,
            PRIMARY KEY(day, surah, ayah)
          )
        ''');
      },
    );
    return LocalStore._(db);
  }

  String _dayKey([DateTime? date]) {
    final d = date ?? DateTime.now();
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  Future<String?> getValue(String key) async {
    final rows = await _db.query('settings', columns: ['value'],
        where: 'key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> setValue(String key, String value) async {
    await _db.insert('settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<int> getInt(String key, {int fallback = 0}) async {
    final value = await getValue(key);
    return int.tryParse(value ?? '') ?? fallback;
  }

  Future<double> getDouble(String key, {double fallback = 0}) async {
    final value = await getValue(key);
    return double.tryParse(value ?? '') ?? fallback;
  }

  Future<bool> getBool(String key, {bool fallback = false}) async {
    final value = await getValue(key);
    return value == null ? fallback : value == 'true';
  }

  Future<void> toggleMark(int surah, int ayah, String kind) async {
    final existing = await _db.query(
      'marks',
      columns: ['id'],
      where: 'surah = ? AND ayah = ? AND kind = ?',
      whereArgs: [surah, ayah, kind],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      await _db.delete('marks', where: 'id = ?', whereArgs: [existing.first['id']]);
    } else {
      await _db.insert('marks', {
        'surah': surah,
        'ayah': ayah,
        'kind': kind,
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<bool> hasMark(int surah, int ayah, String kind) async {
    final rows = await _db.query('marks',
        columns: ['id'],
        where: 'surah = ? AND ayah = ? AND kind = ?',
        whereArgs: [surah, ayah, kind],
        limit: 1);
    return rows.isNotEmpty;
  }

  Future<List<Map<String, Object?>>> getMarks(String kind) {
    return _db.query('marks',
        where: 'kind = ?', whereArgs: [kind], orderBy: 'id DESC');
  }

  Future<void> saveLastRead(int surah, int ayah) async {
    await setValue('last_surah', '$surah');
    await setValue('last_ayah', '$ayah');
  }

  Future<(int, int)?> getLastRead() async {
    final s = await getInt('last_surah', fallback: -1);
    final a = await getInt('last_ayah', fallback: -1);
    if (s < 1 || a < 1) return null;
    return (s, a);
  }

  Future<void> recordVerseRead(int surah, int ayah) async {
    final day = _dayKey();
    final inserted = await _db.insert(
      'activity_verses',
      {'day': day, 'surah': surah, 'ayah': ayah},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    if (inserted > 0) {
      await _db.transaction((txn) async {
        final rows = await txn.query('daily_activity',
            columns: ['verses'], where: 'day = ?', whereArgs: [day], limit: 1);
        if (rows.isEmpty) {
          await txn.insert('daily_activity', {'day': day, 'verses': 1});
        } else {
          final count = rows.first['verses'] as int;
          await txn.update('daily_activity', {'verses': count + 1},
              where: 'day = ?', whereArgs: [day]);
        }
      });
    }
  }

  Future<Map<String, int>> getRecentActivity({int days = 30}) async {
    final start = DateTime.now().subtract(Duration(days: days - 1));
    final rows = await _db.query('daily_activity',
        columns: ['day', 'verses'],
        where: 'day >= ?',
        whereArgs: [_dayKey(start)],
        orderBy: 'day ASC');
    return {for (final row in rows) row['day'] as String: row['verses'] as int};
  }

  Future<int> getStreak() async {
    final rows = await _db.query('daily_activity',
        columns: ['day'], orderBy: 'day DESC', limit: 370);
    if (rows.isEmpty) return 0;
    final active = (rows.map((e) => e['day'] as String)).toSet();
    final today = DateTime.now();
    var cursor = DateTime(today.year, today.month, today.day);
    if (!active.contains(_dayKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    var streak = 0;
    while (active.contains(_dayKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  Future<void> close() => _db.close();
}
