import 'dart:convert';

import 'package:flutter/foundation.dart' show protected;

import '../models/pit_shift.dart';
import 'desktop_collection_sync_service.dart';
import 'pit_shift_sync_service.dart';

class DesktopPitShiftSyncService extends DesktopCollectionSyncService<PitShift>
    implements PitShiftSyncService {
  DesktopPitShiftSyncService({
    required super.firestore,
    super.pollInterval,
    super.onPollError,
  }) : super(collection: 'pitShifts', fromJson: PitShift.fromJson);

  @override
  @protected
  DateTime updatedAtOf(PitShift shift) => shift.updatedAt;

  @override
  @protected
  String fingerprintOf(PitShift s) => jsonEncode(s.toJson());
}
