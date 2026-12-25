import 'dart:async';

import 'package:spectrumpit/src/models/borrow_record.dart';
import 'package:spectrumpit/src/services/borrow_sync_service.dart';

import 'fake_pit_sync.dart';

class FakeBorrowSyncService
    implements BorrowSyncService, FakePitSync<BorrowRecord> {
  final Map<String, BorrowRecord> _items = {};
  final StreamController<List<BorrowRecord>> _controller =
      StreamController<List<BorrowRecord>>.broadcast();

  @override
  final List<BorrowRecord> upserts = [];
  @override
  final List<String> deletes = [];

  @override
  void emit(List<BorrowRecord> items) => _controller.add(items);

  @override
  void emitError(Object error) => _controller.addError(error);

  @override
  Future<void> upsert(BorrowRecord record) async {
    upserts.add(record);
    _items[record.id] = record;
  }

  @override
  Future<void> delete(String id) async {
    deletes.add(id);
    _items.remove(id);
  }

  @override
  Stream<List<BorrowRecord>> streamAll() => _controller.stream;
}
