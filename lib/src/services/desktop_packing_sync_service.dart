import 'package:flutter/foundation.dart' show protected;

import '../models/packing_record.dart';
import 'desktop_collection_sync_service.dart';
import 'packing_sync_service.dart';

class DesktopPackingSyncService
    extends DesktopCollectionSyncService<PackingRecord>
    implements PackingSyncService {
  DesktopPackingSyncService({
    required super.firestore,
    super.pollInterval,
    super.onPollError,
  }) : super(collection: 'packingRecords', fromJson: PackingRecord.fromJson);

  @override
  @protected
  DateTime updatedAtOf(PackingRecord record) => record.updatedAt;

  @override
  @protected
  String fingerprintOf(PackingRecord i) =>
      '${i.id}:${i.itemId}:${i.packingStatus.name}:'
      '${i.photoRef ?? ''}:${i.updatedAt.toIso8601String()}';
}
