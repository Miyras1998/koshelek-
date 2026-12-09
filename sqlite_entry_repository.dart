import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../domain/entry.dart';
import 'entry_repository.dart';

class SqliteEntryRepository implements EntryRepository {
  SqliteEntryRepository._(this._db);
  final Database _db;

  static Future<SqliteEntryRepository> open() async {
    final path = p.join(await getDatabasesPath(), 'hamiyan.db');
    final db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE entries(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            type TEXT NOT NULL,
            amount INTEGER NOT NULL,
            title TEXT NOT NULL,
            date TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )''');
        await db.execute('CREATE INDEX idx_entries_date ON entries(date)');
      },
    );
    return SqliteEntryRepository._(db);
  }

  static String _dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static Map<String, Object?> _toMap(Entry e) => {
        if (e.id != null) 'id': e.id,
        'type': e.isIncome ? 'income' : 'expense',
        'amount': e.amount,
        'title': e.title,
        'date': _dateKey(e.date),
        'created_at': e.createdAt.millisecondsSinceEpoch,
      };

  static Entry _fromMap(Map<String, Object?> m) {
    final parts = (m['date'] as String).split('-');
    return Entry(
      id: m['id'] as int,
      type: m['type'] == 'income' ? EntryType.income : EntryType.expense,
      amount: m['amount'] as int,
      title: m['title'] as String,
      date: DateTime(
          int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2])),
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
    );
  }

  @override
  Future<List<Entry>> getAll() async {
    final rows =
        await _db.query('entries', orderBy: 'date DESC, created_at DESC');
    return rows.map(_fromMap).toList();
  }

  @override
  Future<void> add(Entry entry) async {
    await _db.insert('entries', _toMap(entry)..remove('id'));
  }

  @override
  Future<void> addAll(List<Entry> entries) async {
    final batch = _db.batch();
    for (final e in entries) {
      batch.insert('entries', _toMap(e)..remove('id'));
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<void> update(Entry entry) async {
    await _db.update('entries', _toMap(entry),
        where: 'id = ?', whereArgs: [entry.id]);
  }

  @override
  Future<void> delete(int id) async {
    await _db.delete('entries', where: 'id = ?', whereArgs: [id]);
  }
}
