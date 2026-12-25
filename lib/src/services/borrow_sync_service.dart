import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/borrow_record.dart';

abstract class BorrowSyncService {
  Future<void> upsert(BorrowRecord record);

  Future<void> delete(String id);

  Stream<List<BorrowRecord>> streamAll();
}

class FirestoreBorrowSyncService implements BorrowSyncService {
  FirestoreBorrowSyncService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('borrowRecords');

  @override
  Future<void> upsert(BorrowRecord record) => _collection.doc(record.id).set({
    ...record.toJson(),

    'updatedAtTs': FieldValue.serverTimestamp(),
  });

  @override
  Future<void> delete(String id) => _collection.doc(id).delete();

  @override
  Stream<List<BorrowRecord>> streamAll() =>
      _collection.snapshots().map(_itemsFrom);

  List<BorrowRecord> _itemsFrom(QuerySnapshot<Map<String, dynamic>> snapshot) =>
      snapshot.docs
          .map((doc) => BorrowRecord.fromJson(doc.id, doc.data()))
          .toList();
}

class LocalBorrowSyncService implements BorrowSyncService {
  @override
  Future<void> upsert(BorrowRecord record) async {}

  @override
  Future<void> delete(String id) async {}

  @override
  Stream<List<BorrowRecord>> streamAll() =>
      const Stream<List<BorrowRecord>>.empty();
}
