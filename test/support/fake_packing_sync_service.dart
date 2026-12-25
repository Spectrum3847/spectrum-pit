import 'dart:async';

import 'package:spectrumpit/src/models/packing_record.dart';
import 'package:spectrumpit/src/services/packing_sync_service.dart';

import 'fake_pit_sync.dart';

class FakePackingSyncService
    implements PackingSyncService, FakePitSync<PackingRecord> {
  final Map<String, PackingRecord> _items = {};
  final StreamController<List<PackingRecord>> _controller =
      StreamController<List<PackingRecord>>.broadcast();

  @override
  final List<PackingRecord> upserts = [];
  @override
  final List<String> deletes = [];

  @override
  void emit(List<PackingRecord> items) => _controller.add(items);

  @override
  void emitError(Object error) => _controller.addError(error);

  @override
  Future<void> upsert(PackingRecord record) async {
    upserts.add(record);
    _items[record.id] = record;
  }

  @override
  Future<void> delete(String id) async {
    deletes.add(id);
    _items.remove(id);
  }

  @override
  Stream<List<PackingRecord>> streamAll() => _controller.stream;
}
