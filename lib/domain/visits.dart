enum Outcome { order, followUp, declined, closed }

class Visit {
  final String id, shop, note;
  final Outcome outcome;
  final DateTime time;
  final bool synced;
  Visit({
    required this.id,
    required String shop,
    required this.outcome,
    required String note,
    required this.time,
    this.synced = false,
  }) : shop = shop.trim(),
       note = note.trim() {
    if (this.shop.isEmpty) throw ArgumentError('Shop name is required');
  }
}

abstract interface class VisitStore {
  Future<void> save(Visit visit);
  Future<List<Visit>> today(DateTime now);
  Future<List<Visit>> pending();
  Future<void> acknowledge(String id);
}

abstract interface class VisitEndpoint {
  Future<void> put(Visit visit);
}

class Offline implements Exception {}

class SyncVisits {
  final VisitStore store;
  final VisitEndpoint endpoint;
  SyncVisits(this.store, this.endpoint);

  // Each acknowledgment is committed independently. An interrupted pass
  // leaves only unacknowledged rows for the next pass.
  Future<bool> run() async {
    var complete = true;
    for (final visit in await store.pending()) {
      try {
        await endpoint.put(visit).timeout(const Duration(seconds: 10));
      } on Offline {
        return false;
      } on Exception {
        complete = false;
        continue;
      }
      await store.acknowledge(visit.id);
    }
    return complete;
  }

  static Duration retryDelay(int failures) =>
      Duration(seconds: 3 << (failures - 1).clamp(0, 4));
}
