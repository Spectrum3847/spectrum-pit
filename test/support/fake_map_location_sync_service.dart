import 'dart:async';

import 'package:spectrumpit/src/models/map_location.dart';
import 'package:spectrumpit/src/services/map_location_sync_service.dart';

import 'fake_pit_sync.dart';

class FakeMapLocationSyncService
    implements MapLocationSyncService, FakePitSync<MapLocation> {
  final Map<String, MapLocation> _items = {};
  final StreamController<List<MapLocation>> _controller =
      StreamController<List<MapLocation>>.broadcast();

  @override
  final List<MapLocation> upserts = [];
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
  void emit(List<MapLocation> items) => _controller.add(items);

  @override
  void emitError(Object error) => _controller.addError(error);

  @override
  Future<void> upsert(MapLocation location) async {
    _throwIfConfigured();
    upserts.add(location);
    _items[location.id] = location;
  }

  @override
  Future<void> delete(String id) async {
    _throwIfConfigured();
    deletes.add(id);
    _items.remove(id);
  }

  @override
  Stream<List<MapLocation>> streamAll() => _controller.stream;
}
