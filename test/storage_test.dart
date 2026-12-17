import 'dart:io';
import 'package:field_log/data/local.dart';
import 'package:field_log/domain/visits.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  test(
    'pending survives reopen, day boundaries and interrupted acknowledgments',
    () async {
      final dir = await Directory.systemTemp.createTemp('field-log-');
      final path = '${dir.path}/test.db';
      var db = await openLog(databaseFactoryFfi, path);
      addTearDown(() async {
        await db.close();
        await dir.delete(recursive: true);
      });
      final day = DateTime(2026, 12, 18);
      for (final offset in [-1, 0, 1, 1440]) {
        await SqlVisits(db).save(
          Visit(
            id: '$offset',
            shop: 'Market',
            outcome: Outcome.closed,
            note: 'Back later',
            time: day.add(Duration(minutes: offset)),
          ),
        );
      }
      await db.close();
      db = await openLog(databaseFactoryFfi, path);
      final store = SqlVisits(db);
      expect((await store.today(day)).map((v) => v.id), ['1', '0']);
      final endpoint = LocalEndpoint(db);
      final sync = SyncVisits(store, endpoint);
      expect(await sync.run(), false);
      expect(await store.pending(), hasLength(4));
      endpoint.online = true;
      await endpoint.put((await store.pending()).first);
      // Simulate losing the response and repeating a previously accepted ID.
      expect(await sync.run(), true);
      expect(await db.query('receipts'), hasLength(4));
      await db.close();
      db = await openLog(databaseFactoryFfi, path);
      expect(await SqlVisits(db).pending(), isEmpty);
      expect((await SqlVisits(db).today(day)).every((v) => v.synced), isTrue);
    },
  );
  test('backoff is bounded', () {
    expect(
      [1, 2, 3, 4, 5, 6, 100].map((n) => SyncVisits.retryDelay(n).inSeconds),
      [3, 6, 12, 24, 48, 48, 48],
    );
  });
}
