import 'package:flutter/foundation.dart' show protected;

import '../models/borrow_record.dart';
import 'desktop_collection_sync_service.dart';
import 'borrow_sync_service.dart';

class DesktopBorrowSyncService
    extends DesktopCollectionSyncService<BorrowRecord>
    implements BorrowSyncService {
  DesktopBorrowSyncService({
    required super.firestore,
    super.pollInterval,
    super.onPollError,
  }) : super(collection: 'borrowRecords', fromJson: BorrowRecord.fromJson);

  @override
  @protected
  DateTime updatedAtOf(BorrowRecord record) => record.updatedAt;

  @override
  @protected
  String fingerprintOf(BorrowRecord i) =>
      '${i.id}:${i.itemId ?? ''}:${i.toolName}:${i.teamName}:'
      '${i.teamNumber}:${i.competition}:'
      '${i.checkedOutAt.toIso8601String()}:'
      '${i.estimatedReturn?.toIso8601String() ?? ''}:'
      '${i.checkedInAt?.toIso8601String() ?? ''}:'
      '${i.returned}:${i.updatedAt.toIso8601String()}';
}
