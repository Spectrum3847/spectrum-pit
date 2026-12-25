import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spectrumpit/src/models/inventory_item.dart';
import 'package:spectrumpit/src/services/spectrum_auth_service.dart';
import 'package:spectrumpit/src/state/inventory_controller.dart';

import 'support/fake_inventory_sync_service.dart';
import 'support/fake_spectrum_auth_service.dart';
import 'support/pit_controller_suite.dart';

InventoryItem _item(String id, {String name = 'Drill'}) => InventoryItem(
  id: id,
  name: name,
  labLocation: 'Shelf A',
  pitLocation: 'Bin 1',
  status: InventoryStatus.inLab,
  updatedAt: DateTime.utc(2026, 1, 1),
);

const _signedInUser = SpectrumUser(uid: 'uid-1', displayName: 'Tester');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeInventorySyncService sync;

  setUp(() {
    sync = FakeInventorySyncService();
    SharedPreferences.setMockInitialValues({});
  });

  pitControllerSuite<InventoryItem, FakeInventorySyncService>(
    cacheKey: 'pit_inventory_cache',
    newSync: FakeInventorySyncService.new,
    newController: (auth, sync) =>
        InventoryController(authService: auth, syncService: sync),
    item: _item,
  );

  test(
    'a delete reaches the server after an upsert already in flight',
    () async {
      final controller = InventoryController(
        authService: FakeSpectrumAuthService(initialUser: _signedInUser),
        syncService: sync,
      );
      addTearDown(controller.dispose);
      await controller.bootstrap();

      sync.holdUpsert = Completer<void>();
      final writing = controller.upsert(_item('a', name: 'Drill'));

      final deleting = controller.delete('a');
      sync.holdUpsert!.complete();
      await writing;
      await deleting;

      expect(sync.serverOps, <String>['upsert:a', 'delete:a']);
      expect(sync.storedIds, isEmpty, reason: 'the deleted item came back');
    },
  );

  test('writes to different ids do not wait on each other', () async {
    final controller = InventoryController(
      authService: FakeSpectrumAuthService(initialUser: _signedInUser),
      syncService: sync,
    );
    addTearDown(controller.dispose);
    await controller.bootstrap();

    sync.holdUpsert = Completer<void>();
    final blocked = controller.upsert(_item('a'));

    await controller.delete('b');
    expect(sync.serverOps, <String>['delete:b']);

    sync.holdUpsert!.complete();
    await blocked;
    expect(sync.serverOps, <String>['delete:b', 'upsert:a']);
  });

  test('a second consecutive failed write rolls back to the last confirmed '
      'value, not the prior failed one', () async {
    final controller = InventoryController(
      authService: FakeSpectrumAuthService(initialUser: _signedInUser),
      syncService: sync,
    );
    addTearDown(controller.dispose);
    await controller.bootstrap();

    await controller.upsert(_item('a', name: 'A'));
    expect(controller.items.single.name, 'A');

    sync.failSchedule.addAll(['b failed', 'c failed']);
    final writingB = controller
        .upsert(_item('a', name: 'B'))
        .catchError((_) {});
    final writingC = controller
        .upsert(_item('a', name: 'C'))
        .catchError((_) {});
    await writingB;
    await writingC;

    expect(controller.items.single.name, 'A');
  });
}
