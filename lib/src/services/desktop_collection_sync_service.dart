import 'package:firestore_client/firestore_client.dart' as fc;
import 'package:flutter/foundation.dart' show protected;

import '../models/pit_model.dart';
import 'desktop_polling.dart';
import 'in_flight_local_writes.dart';

abstract class DesktopCollectionSyncService<T extends PitModel> {
  DesktopCollectionSyncService({
    required this._collection,
    required this._fromJson,
    required this._firestore,
    this._pollInterval = const Duration(seconds: 30),
    this._onPollError,
  });

  final String _collection;
  final T Function(String id, Map<String, dynamic> fields) _fromJson;
  final fc.Firestore _firestore;
  final Duration _pollInterval;

  final void Function(Object error)? _onPollError;

  final InFlightLocalWrites<T> _inFlightWrites = InFlightLocalWrites<T>();

  @protected
  DateTime updatedAtOf(T item);

  @protected
  String fingerprintOf(T item);

  Future<void> upsert(T item) async {
    final token = _inFlightWrites.beginPush(item.id, item);
    try {
      await _firestore.setDocument('$_collection/${item.id}', {
        ...item.toJson(),
        'updatedAtTs': updatedAtOf(item).toUtc(),
      });

      _inFlightWrites.recordPush(item.id, item, token);
    } finally {
      _inFlightWrites.endWrite(item.id, token);
    }
  }

  Future<void> delete(String id) async {
    final token = _inFlightWrites.beginDelete(id);
    try {
      await _firestore.deleteDocument('$_collection/$id');

      _inFlightWrites.recordDelete(id, token);
    } finally {
      _inFlightWrites.endWrite(id, token);
    }
  }

  Stream<List<T>> streamAll() => pollStream<List<T>>(
    interval: _pollInterval,
    fetch: _fetch,
    fingerprint: (items) => items.map(fingerprintOf).join('|'),
    label: _collection,
    onPollError: _onPollError,
  );

  Future<List<T>> _fetch() async {
    final window = _inFlightWrites.beginFetch();
    try {
      final docs = await _firestore.listDocuments(_collection);
      final fetched = <String, T>{
        for (final d in docs) d.id: _fromJson(d.id, d.fields),
      };
      return _inFlightWrites.resolve(window, fetched).values.toList()
        ..sort((a, b) => a.id.compareTo(b.id));
    } catch (_) {
      _inFlightWrites.abandonFetch(window);
      rethrow;
    }
  }
}
