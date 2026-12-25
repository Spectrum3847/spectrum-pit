import 'dart:convert';

import 'package:firestore_client/firestore_client.dart' as fc;

import 'desktop_polling.dart';

import '../models/scout_shift_mirror.dart';
import 'scout_shift_mirror_sync_service.dart';

class DesktopScoutShiftMirrorSyncService
    implements ScoutShiftMirrorSyncService {
  DesktopScoutShiftMirrorSyncService({
    required this._firestore,
    this._pollInterval = const Duration(seconds: 30),
    this._onPollError,
  });

  final fc.Firestore _firestore;
  final Duration _pollInterval;

  final void Function(Object error)? _onPollError;

  @override
  Stream<List<ScoutShiftMirror>> streamAll() =>
      pollStream<List<ScoutShiftMirror>>(
        interval: _pollInterval,
        fetch: () async {
          final docs = await _firestore.listDocuments('scoutShifts');
          return docs
              .map((d) => ScoutShiftMirror.fromJson(d.id, d.fields))
              .toList()
            ..sort((a, b) => a.eventKey.compareTo(b.eventKey));
        },
        fingerprint: (mirrors) => mirrors.map(_fingerprint).join('|'),
        label: 'scoutShifts',
        onPollError: _onPollError,
      );

  String _fingerprint(ScoutShiftMirror m) => jsonEncode(m.toJson());
}
