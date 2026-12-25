import 'dart:async';

import 'package:spectrumpit/src/models/pit_shift.dart';
import 'package:spectrumpit/src/services/pit_shift_sync_service.dart';

import 'fake_pit_sync.dart';

class FakePitShiftSyncService
    implements PitShiftSyncService, FakePitSync<PitShift> {
  final Map<String, PitShift> _items = {};
  final StreamController<List<PitShift>> _controller =
      StreamController<List<PitShift>>.broadcast();

  @override
  final List<PitShift> upserts = [];
  @override
  final List<String> deletes = [];

  Object? failWith;

  void _throwIfConfigured() {
    final failure = failWith;
    if (failure == null) return;
    failWith = null;
    throw failure;
  }

  @override
  void emit(List<PitShift> items) => _controller.add(items);

  @override
  void emitError(Object error) => _controller.addError(error);

  @override
  Future<void> upsert(PitShift shift) async {
    _throwIfConfigured();
    upserts.add(shift);
    _items[shift.id] = shift;
  }

  @override
  Future<void> delete(String id) async {
    _throwIfConfigured();
    deletes.add(id);
    _items.remove(id);
  }

  @override
  Stream<List<PitShift>> streamAll() => _controller.stream;
}
