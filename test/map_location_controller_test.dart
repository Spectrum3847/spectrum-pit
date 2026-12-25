import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spectrumpit/src/models/map_location.dart';
import 'package:spectrumpit/src/state/map_location_controller.dart';

import 'support/fake_map_location_sync_service.dart';
import 'support/fake_spectrum_auth_service.dart';
import 'support/pit_controller_suite.dart';

MapLocation _loc(
  String id, {
  String name = 'Pin',
  MapType mapType = MapType.lab,
}) => MapLocation(
  id: id,
  name: name,
  mapType: mapType,
  x: 0.5,
  y: 0.5,
  updatedAt: DateTime.utc(2026, 1, 1),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  pitControllerSuite<MapLocation, FakeMapLocationSyncService>(
    cacheKey: 'pit_map_locations_cache',
    newSync: FakeMapLocationSyncService.new,
    newController: (auth, sync) =>
        MapLocationController(authService: auth, syncService: sync),
    item: _loc,
  );

  test('locationsForMap filters by map type', () async {
    final sync = FakeMapLocationSyncService();
    final controller = MapLocationController(
      authService: FakeSpectrumAuthService(),
      syncService: sync,
    );
    await controller.bootstrap();
    await controller.upsert(_loc('lab-1', mapType: MapType.lab));
    await controller.upsert(_loc('pit-1', mapType: MapType.pit));

    expect(controller.locationsForMap(MapType.lab).length, 1);
    expect(controller.locationsForMap(MapType.pit).length, 1);
    expect(controller.locationsForMap(MapType.lab).single.id, 'lab-1');
    controller.dispose();
  });
}
