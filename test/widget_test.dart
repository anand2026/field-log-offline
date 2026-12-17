import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:field_log/domain/visits.dart';
import 'package:field_log/presentation/log_controller.dart';
import 'package:field_log/presentation/screens.dart';

class MemoryStore implements VisitStore {
  Visit? row;
  bool saved = false;
  bool diskFull = false;
  @override
  Future<void> save(Visit visit) async {
    if (diskFull) throw Exception();
    row = visit;
  }

  @override
  Future<void> acknowledge(String id) async {
    saved = true;
  }

  @override
  Future<List<Visit>> pending() async => saved || row == null ? [] : [row!];
  @override
  Future<List<Visit>> today(DateTime now) async => row == null
      ? []
      : [
          Visit(
            id: row!.id,
            shop: row!.shop,
            outcome: row!.outcome,
            note: row!.note,
            time: row!.time,
            synced: saved,
          ),
        ];
}

class Flaky implements VisitEndpoint {
  int attempts = 0;
  @override
  Future<void> put(Visit visit) async {
    if (++attempts == 1) throw Exception('try later');
  }
}

void main() {
  testWidgets(
    'validate, retain input on write failure, save offline and retry after reconnect',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = MemoryStore();
      final endpoint = Flaky();
      final log = LogController(store, SyncVisits(store, endpoint), (_) {});
      addTearDown(log.dispose);
      await log.refresh();
      await tester.pumpWidget(MaterialApp(theme: logTheme, home: Today(log)));
      Future<void> tap(String label) async {
        await tester.ensureVisible(find.text(label));
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      await tap('Log visit');
      await tap('Save visit');
      expect(find.text('Select an outcome'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, '  City Mart  ');
      await tap('Follow up');
      await tester.enterText(find.byType(TextField).last, 'Call Friday');
      store.diskFull = true;
      await tap('Save visit');
      expect(find.textContaining('Could not save'), findsOneWidget);
      store.diskFull = false;
      await tap('Save visit');
      expect(find.text('City Mart'), findsOneWidget);
      expect(find.text('Call Friday'), findsOneWidget);
      expect(find.text('Pending sync'), findsOneWidget);
      expect(endpoint.attempts, 0);
      log.network(true);
      await tester.pumpAndSettle();
      expect(endpoint.attempts, 1);
      expect(store.saved, isFalse);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(endpoint.attempts, 2);
      expect(store.saved, isTrue);
      expect(find.text('Pending sync'), findsNothing);
    },
  );
}
