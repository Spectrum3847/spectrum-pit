import 'dart:async';
import 'dart:convert';

import 'package:firestore_client/firestore_client.dart' as fc;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:spectrumpit/src/services/desktop_borrow_sync_service.dart';
import 'package:spectrumpit/src/services/desktop_inventory_sync_service.dart';
import 'package:spectrumpit/src/services/desktop_map_location_sync_service.dart';
import 'package:spectrumpit/src/services/desktop_packing_sync_service.dart';
import 'package:spectrumpit/src/services/desktop_pit_shift_sync_service.dart';
import 'package:spectrumpit/src/services/desktop_scout_shift_mirror_sync_service.dart';
import 'package:spectrumpit/src/services/desktop_user_role_service.dart';

const _interval = Duration(milliseconds: 5);

void main() {
  final streams = <String, Stream<Object> Function(fc.Firestore)>{
    'borrow': (f) => DesktopBorrowSyncService(
      firestore: f,
      pollInterval: _interval,
    ).streamAll(),
    'inventory': (f) => DesktopInventorySyncService(
      firestore: f,
      pollInterval: _interval,
    ).streamAll(),
    'map location': (f) => DesktopMapLocationSyncService(
      firestore: f,
      pollInterval: _interval,
    ).streamAll(),
    'packing': (f) => DesktopPackingSyncService(
      firestore: f,
      pollInterval: _interval,
    ).streamAll(),
    'pit shift': (f) => DesktopPitShiftSyncService(
      firestore: f,
      pollInterval: _interval,
    ).streamAll(),
    'scout shift mirror': (f) => DesktopScoutShiftMirrorSyncService(
      firestore: f,
      pollInterval: _interval,
    ).streamAll(),
    'user role': (f) => DesktopUserRoleService(
      firestore: f,
      pollInterval: _interval,
    ).streamAllProfiles(),
  };

  for (final MapEntry(key: name, value: open) in streams.entries) {
    test('$name stops fetching once cancelled', () async {
      var fetches = 0;
      final firestore = fc.Firestore(
        projectId: 'p',
        idTokenProvider: () async => 'token',
        httpClient: MockClient((_) async {
          fetches++;
          return http.Response(jsonEncode({'documents': <Object>[]}), 200);
        }),
      );
      final first = Completer<void>();
      final subscription = open(firestore).listen((_) {
        if (!first.isCompleted) first.complete();
      });
      await first.future;

      await Future<void>.delayed(_interval * 4);

      unawaited(subscription.cancel());
      final atCancel = fetches;
      await Future<void>.delayed(_interval * 20);

      expect(fetches, atCancel);
    });
  }
}
