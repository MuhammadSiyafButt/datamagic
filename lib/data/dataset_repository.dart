
import 'package:cloud_firestore/cloud_firestore.dart';

/// A reference to an uploaded dataset stored in Firestore.
///
/// Each dataset belongs to the user who uploaded it (`ownerId`). Security rules
/// enforce that users can only read/write their own datasets.
class DatasetRecord {
  final String id;
  final String ownerId;
  final String name;
  final String type;
  final List<String> headers;
  final int rowCount;
  final DateTime uploadedAt;

  const DatasetRecord({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.type,
    required this.headers,
    required this.rowCount,
    required this.uploadedAt,
  });

  /// Serialise this record for Firestore.
  Map<String, dynamic> toMap() {
    return {
      'ownerId': ownerId,
      'name': name,
      'type': type,
      'headers': headers,
      'rowCount': rowCount,
      'uploadedAt': uploadedAt,
    };
  }

  /// Deserialise from a Firestore document map.
  factory DatasetRecord.fromMap(String id, Map<String, dynamic> data) {
    return DatasetRecord(
      id: id,
      ownerId: data['ownerId'] as String? ?? '',
      name: data['name'] as String? ?? 'Untitled',
      type: data['type'] as String? ?? '',
      headers: List<String>.from(data['headers'] ?? const []),
      rowCount: data['rowCount'] as int? ?? 0,
      uploadedAt: (data['uploadedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  factory DatasetRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return DatasetRecord.fromMap(doc.id, doc.data() ?? {});
  }
}

class DatasetRepository {
  final FirebaseFirestore _db;
  DatasetRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _datasets =>
      _db.collection('datasets');

  /// Stream of datasets owned by [uid], newest first (sorted client-side so no
  /// composite index is required).
  Stream<List<DatasetRecord>> watchDatasets({required String uid}) {
    return _datasets
        .where('ownerId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
          final records =
              snapshot.docs.map(DatasetRecord.fromDoc).toList(growable: false)
            ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
          return records;
        });
  }

  /// Optional client-side search over datasets already filtered by owner.
  Stream<List<DatasetRecord>> watchDatasetsSearch({
    required String uid,
    required String query,
  }) {
    final normalised = query.trim().toLowerCase();
    return watchDatasets(uid: uid).map((records) {
      if (normalised.isEmpty) {
        return records;
      }
      return records
          .where((r) => r.name.toLowerCase().contains(normalised))
          .toList(growable: false);
    });
  }

  Future<String> createDataset({
    required String ownerId,
    required String name,
    required String type,
    required List<String> headers,
    required List<List<dynamic>> rows,
  }) async {
    final doc = _datasets.doc();
    final batchSize = 400;
    await doc.set({
      'ownerId': ownerId,
      'name': name,
      'type': type,
      'headers': headers,
      'rowCount': rows.length,
      'uploadedAt': FieldValue.serverTimestamp(),
    });

    for (var start = 0; start < rows.length; start += batchSize) {
      final batch = _db.batch();
      final end = (start + batchSize < rows.length) ? start + batchSize : rows.length;
      for (var i = start; i < end; i++) {
        final values = rows[i];
        final row = <String, dynamic>{};
        for (var c = 0; c < headers.length; c++) {
          row[headers[c]] = c < values.length ? _safeValue(values[c]) : null;
        }
        batch.set(doc.collection('rows').doc('row_${i.toString().padLeft(8, '0')}'), {
          'values': row,
          'position': i,
        });
      }
      await batch.commit();
    }
    return doc.id;
  }

  dynamic _safeValue(dynamic value) {
    if (value == null || value is String || value is num || value is bool) return value;
    return value.toString();
  }

  Future<DatasetRecord?> getDataset(String datasetId) async {
    final doc = await _datasets.doc(datasetId).get();
    return doc.exists ? DatasetRecord.fromDoc(doc) : null;
  }

  Stream<List<Map<String, dynamic>>> watchRows(String datasetId) {
    return _datasets.doc(datasetId).collection('rows')
        .orderBy('position').snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => {
            ...Map<String, dynamic>.from(doc.data()['values'] ?? {}),
            '_position': doc.data()['position'] as int? ?? 0,
          })
          .toList(),
    );
  }

  Future<void> updateRow(String datasetId, int position,
      Map<String, dynamic> values) async {
    final id = 'row_${position.toString().padLeft(8, '0')}';
    await _datasets.doc(datasetId).collection('rows').doc(id).update({
      'values': values,
    });
  }

  Future<void> addRow(String datasetId, Map<String, dynamic> values) async {
    final ref = _datasets.doc(datasetId);
    final rows = ref.collection('rows');
    final last = await rows.orderBy('position', descending: true).limit(1).get();
    final next = last.docs.isEmpty ? 0 : (last.docs.first.data()['position'] as int) + 1;
    final batch = _db.batch();
    batch.set(rows.doc('row_${next.toString().padLeft(8, '0')}'), {
      'values': values,
      'position': next,
    });
    batch.update(ref, {'rowCount': FieldValue.increment(1)});
    await batch.commit();
  }

  Future<void> deleteRow(String datasetId, int position) async {
    final ref = _datasets.doc(datasetId);
    final batch = _db.batch();
    batch.delete(ref.collection('rows').doc('row_${position.toString().padLeft(8, '0')}'));
    batch.update(ref, {'rowCount': FieldValue.increment(-1)});
    await batch.commit();
  }

  Future<void> deleteDataset(String datasetId) async {
    final ref = _datasets.doc(datasetId);
    while (true) {
      final page = await ref.collection('rows').limit(400).get();
      if (page.docs.isEmpty) break;
      final batch = _db.batch();
      for (final doc in page.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
    await ref.delete();
  }
}
