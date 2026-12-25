import 'package:flutter/foundation.dart' show protected;

import '../models/inventory_item.dart';
import 'desktop_collection_sync_service.dart';
import 'inventory_sync_service.dart';

class DesktopInventorySyncService
    extends DesktopCollectionSyncService<InventoryItem>
    implements InventorySyncService {
  DesktopInventorySyncService({
    required super.firestore,
    super.pollInterval,
    super.onPollError,
  }) : super(collection: 'inventoryItems', fromJson: InventoryItem.fromJson);

  @override
  @protected
  DateTime updatedAtOf(InventoryItem item) => item.updatedAt;

  @override
  @protected
  String fingerprintOf(InventoryItem i) =>
      '${i.id}:${i.name}:${i.labLocation}:${i.pitLocation}:'
      '${i.mapRef ?? ''}:${i.status.name}:'
      '${i.updatedAt.toIso8601String()}';
}
