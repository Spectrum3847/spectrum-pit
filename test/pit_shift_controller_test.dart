import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spectrumpit/src/models/pit_shift.dart';
import 'package:spectrumpit/src/services/spectrum_auth_service.dart';
import 'package:spectrumpit/src/state/pit_shift_controller.dart';

import 'support/fake_pit_shift_sync_service.dart';
import 'support/fake_spectrum_auth_service.dart';
import 'support/pit_controller_suite.dart';

PitShift _shift(
  String id, {
  String label = 'Shift',
  ShiftKind kind = ShiftKind.pitDuty,
  String competition = 'Houston',
  List<String> assignedUids = const ['uid-1'],
  int? startMatch,
  int? endMatch,
  DateTime? startsAt,
  DateTime? endsAt,
}) => PitShift(
  id: id,
  label: label,
  kind: kind,
  competition: competition,
  assignedUids: assignedUids,
  assignedNames: const ['Tester'],
  startMatch: startMatch,
  endMatch: endMatch,
  startsAt: startsAt,
  endsAt: endsAt,
  updatedAt: DateTime.utc(2026, 1, 1),
);

DateTime _at(int hour) => DateTime.utc(2026, 4, 10, hour);

const _signedInUser = SpectrumUser(uid: 'uid-1', displayName: 'Tester');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  pitControllerSuite<PitShift, FakePitShiftSyncService>(
    cacheKey: 'pit_shifts_cache',
    newSync: FakePitShiftSyncService.new,
    newController: (auth, sync) =>
        PitShiftController(authService: auth, syncService: sync),
    item: (id) => _shift(id, startMatch: 1),
  );

  test('shiftsForCompetition filters and orders the schedule', () async {
    final sync = FakePitShiftSyncService();
    final controller = PitShiftController(
      authService: FakeSpectrumAuthService(initialUser: _signedInUser),
      syncService: sync,
    );
    await controller.bootstrap();

    sync.emit([
      _shift('no-range', label: 'Floating'),
      _shift('timed-late', startsAt: _at(16), endsAt: _at(18)),
      _shift('match-late', startMatch: 40, endMatch: 50),
      _shift('timed-early', startsAt: _at(8), endsAt: _at(10)),
      _shift('match-early', startMatch: 1, endMatch: 20),
      _shift('other-event', competition: 'Worlds', startMatch: 1),
    ]);
    await Future<void>.delayed(Duration.zero);

    expect(controller.shiftsForCompetition('Houston').map((s) => s.id), [
      'match-early',
      'match-late',
      'timed-early',
      'timed-late',
      'no-range',
    ]);
    expect(controller.shiftsForCompetition('Worlds').map((s) => s.id), [
      'other-event',
    ]);
    controller.dispose();
  });

  test('conflicts reports overlapping shifts for a shared assignee', () async {
    final sync = FakePitShiftSyncService();
    final controller = PitShiftController(
      authService: FakeSpectrumAuthService(initialUser: _signedInUser),
      syncService: sync,
    );
    await controller.bootstrap();

    sync.emit([
      _shift('duty', startsAt: _at(8), endsAt: _at(12)),
      _shift(
        'away',
        kind: ShiftKind.unavailable,
        startsAt: _at(10),
        endsAt: _at(14),
      ),
      _shift('clear', startsAt: _at(14), endsAt: _at(16)),
    ]);
    await Future<void>.delayed(Duration.zero);

    expect(controller.conflicts.length, 1);
    expect(controller.conflicts.single.first.id, 'duty');
    expect(controller.conflicts.single.second.id, 'away');
    controller.dispose();
  });
}
