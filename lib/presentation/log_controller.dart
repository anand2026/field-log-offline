import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../domain/visits.dart';

class LogController extends ChangeNotifier {
  final VisitStore store;
  final SyncVisits sync;
  final void Function(bool) setEndpointOnline;
  LogController(this.store, this.sync, this.setEndpointOnline);

  List<Visit> visits = [];
  bool loading = true, busy = false, failed = false, simulated = false;
  bool _connected = false, _again = false, _disposed = false;
  bool get online => _connected && !simulated;
  int queued = 0, _failures = 0, _revision = 0;
  Timer? _retry;

  Future<void> save(String shop, Outcome outcome, String note) async {
    await store.save(
      Visit(
        id: const Uuid().v4(),
        shop: shop,
        outcome: outcome,
        note: note,
        time: DateTime.now(),
      ),
    );
    if (_disposed) return;
    unawaited(refresh());
    unawaited(retry());
  }

  Future<void> refresh() async {
    final revision = ++_revision;
    try {
      final rows = await store.today(DateTime.now());
      final remaining = await store.pending();
      if (revision != _revision) return;
      visits = rows;
      queued = remaining.length;
      failed = false;
    } catch (_) {
      if (revision == _revision) failed = true;
    }
    loading = false;
    if (!_disposed) notifyListeners();
  }

  void network(bool connected, {bool? simulate}) {
    _connected = connected;
    simulated = simulate ?? simulated;
    setEndpointOnline(online);
    notifyListeners();
    unawaited(retry());
  }

  void toggleSimulation() => network(_connected, simulate: !simulated);

  Future<void> retry() async {
    _retry?.cancel();
    if (!online || _disposed) return;
    if (busy) {
      _again = true;
      return;
    }
    busy = true;
    notifyListeners();
    var success = false;
    try {
      success = await sync.run();
    } catch (_) {
      // A database failure also leaves unacknowledged work for retry.
    }
    await refresh();
    if (_disposed) return;
    busy = false;
    _failures = success ? 0 : _failures + 1;
    if (_again) {
      _again = false;
      unawaited(retry());
    } else if (!success && online) {
      _retry = Timer(SyncVisits.retryDelay(_failures), retry);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    super.dispose();
  }
}
