import 'package:flutter/foundation.dart' show protected;

import '../models/map_location.dart';
import 'desktop_collection_sync_service.dart';
import 'map_location_sync_service.dart';

class DesktopMapLocationSyncService
    extends DesktopCollectionSyncService<MapLocation>
    implements MapLocationSyncService {
  DesktopMapLocationSyncService({
    required super.firestore,
    super.pollInterval,
    super.onPollError,
  }) : super(collection: 'mapLocations', fromJson: MapLocation.fromJson);

  @override
  @protected
  DateTime updatedAtOf(MapLocation location) => location.updatedAt;

  @override
  @protected
  String fingerprintOf(MapLocation i) =>
      '${i.id}:${i.name}:${i.mapType.name}:'
      '${i.x}:${i.y}:${i.inventoryItemId ?? ''}:'
      '${i.updatedAt.toIso8601String()}';
}
