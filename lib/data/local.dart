import 'package:sqflite/sqflite.dart';
import '../domain/visits.dart';

Future<Database> openLog(DatabaseFactory factory, String path) =>
    factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute(
            '''CREATE TABLE visits(
 id TEXT PRIMARY KEY, shop TEXT NOT NULL, outcome TEXT NOT NULL,
 note TEXT NOT NULL, time INTEGER NOT NULL, synced INTEGER NOT NULL DEFAULT 0)''',
          );
          await db.execute('CREATE INDEX visit_time ON visits(time)');
          await db.execute('CREATE INDEX queue ON visits(synced,time)');
          await db.execute('CREATE TABLE receipts(id TEXT PRIMARY KEY)');
        },
      ),
    );

class SqlVisits implements VisitStore {
  final Database db;
  SqlVisits(this.db);

  @override
  Future<void> save(Visit visit) async {
    await db.insert('visits', {
      'id': visit.id,
      'shop': visit.shop,
      'note': visit.note,
      'outcome': visit.outcome.name,
      'time': visit.time.millisecondsSinceEpoch,
    });
  }

  Future<List<Visit>> _query(
    String filter,
    List<Object> args,
    String order,
  ) async {
    final rows = await db.query(
      'visits',
      where: filter,
      whereArgs: args,
      orderBy: order,
    );
    return rows
        .map(
          (r) => Visit(
            id: r['id'] as String,
            shop: r['shop'] as String,
            outcome: Outcome.values.byName(r['outcome'] as String),
            note: r['note'] as String,
            time: DateTime.fromMillisecondsSinceEpoch(r['time'] as int),
            synced: r['synced'] == 1,
          ),
        )
        .toList();
  }

  @override
  Future<List<Visit>> today(DateTime now) {
    final start = DateTime(now.year, now.month, now.day);
    final end = DateTime(now.year, now.month, now.day + 1);
    return _query('time >= ? AND time < ?', [
      start.millisecondsSinceEpoch,
      end.millisecondsSinceEpoch,
    ], 'time DESC, rowid DESC');
  }

  @override
  Future<List<Visit>> pending() => _query('synced = 0', [], 'time ASC');

  @override
  Future<void> acknowledge(String id) async {
    await db.update('visits', {'synced': 1}, where: 'id = ?', whereArgs: [id]);
  }
}

// Simulate a server that acknowledges each client-generated ID once.
class LocalEndpoint implements VisitEndpoint {
  final Database db;
  bool online = false;
  LocalEndpoint(this.db);
  @override
  Future<void> put(Visit visit) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!online) throw Offline();
    await db.insert('receipts', {
      'id': visit.id,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }
}
