import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spectrumpit/src/models/borrow_record.dart';
import 'package:spectrumpit/src/state/borrow_controller.dart';

import 'support/fake_borrow_sync_service.dart';
import 'support/fake_spectrum_auth_service.dart';
import 'support/pit_controller_suite.dart';

BorrowRecord _item(
  String id, {
  String toolName = 'Drill',
  DateTime? estimatedReturn,
  bool returned = false,
}) => BorrowRecord(
  id: id,
  toolName: toolName,
  teamName: 'Robowizards',
  teamNumber: 1234,
  competition: 'Regional',
  checkedOutAt: DateTime.utc(2026, 1, 1),
  estimatedReturn: estimatedReturn,
  returned: returned,
  updatedAt: DateTime.utc(2026, 1, 1),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeBorrowSyncService sync;

  setUp(() {
    sync = FakeBorrowSyncService();
    SharedPreferences.setMockInitialValues({});
  });

  pitControllerSuite<BorrowRecord, FakeBorrowSyncService>(
    cacheKey: 'pit_borrow_cache',
    newSync: FakeBorrowSyncService.new,
    newController: (auth, sync) =>
        BorrowController(authService: auth, syncService: sync),
    item: _item,
  );

  test('overdueCount is zero with no overdue loans', () async {
    final controller = BorrowController(
      authService: FakeSpectrumAuthService(),
      syncService: sync,
    );
    await controller.bootstrap();

    expect(controller.overdueCount, 0);

    final now = DateTime.now();
    await controller.upsert(
      _item('a', estimatedReturn: now.add(const Duration(hours: 1))),
    );
    await controller.upsert(_item('b'));

    expect(controller.overdueCount, 0);
    controller.dispose();
  });

  test(
    'overdueCount counts active loans past their estimated return',
    () async {
      final controller = BorrowController(
        authService: FakeSpectrumAuthService(),
        syncService: sync,
      );
      await controller.bootstrap();
      final now = DateTime.now();
      await controller.upsert(
        _item('a', estimatedReturn: now.subtract(const Duration(hours: 1))),
      );
      await controller.upsert(
        _item('b', estimatedReturn: now.subtract(const Duration(minutes: 5))),
      );
      await controller.upsert(
        _item('c', estimatedReturn: now.add(const Duration(hours: 1))),
      );

      expect(controller.overdueCount, 2);
      controller.dispose();
    },
  );

  test(
    'overdueCount excludes a returned loan past its estimated return',
    () async {
      final controller = BorrowController(
        authService: FakeSpectrumAuthService(),
        syncService: sync,
      );
      await controller.bootstrap();
      final now = DateTime.now();
      await controller.upsert(
        _item(
          'a',
          estimatedReturn: now.subtract(const Duration(hours: 1)),
          returned: true,
        ),
      );

      expect(controller.overdueCount, 0);
      controller.dispose();
    },
  );
}
