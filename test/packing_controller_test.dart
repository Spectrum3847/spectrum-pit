import 'package:flutter_test/flutter_test.dart';
import 'package:spectrumpit/src/models/packing_record.dart';
import 'package:spectrumpit/src/state/packing_controller.dart';

import 'support/fake_packing_sync_service.dart';
import 'support/pit_controller_suite.dart';

PackingRecord _item(String id, {String itemId = 'tool-1'}) => PackingRecord(
  id: id,
  itemId: itemId,
  packingStatus: PackingStatus.packing,
  updatedAt: DateTime.utc(2026, 1, 1),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  pitControllerSuite<PackingRecord, FakePackingSyncService>(
    cacheKey: 'pit_packing_cache',
    newSync: FakePackingSyncService.new,
    newController: (auth, sync) =>
        PackingController(authService: auth, syncService: sync),
    item: _item,
  );
}
