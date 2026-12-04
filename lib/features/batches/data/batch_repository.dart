import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/batch_entity.dart';

/// Repository for batch CRUD operations.
class BatchRepository {
  BatchRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  /// Stream of all batches (active first, then archived).
  Stream<List<Batch>> watchBatches({bool? isActive}) {
    final query = _db.select(_db.batches)
      ..where((b) => b.isDeleted.equals(false));

    if (isActive != null) {
      query..where((b) => b.isActive.equals(isActive));
    }

    query..orderBy([(b) => OrderingTerm((b) => name, OrderingTerm.asc)]);

    return query.map((rows) => rows.map(_fromRow).toList());
  }

  /// Get a single batch by id.
  Future<Batch?> getBatch(String id) async {
    final row = await (_db.select(_db.batches)
          ..where((b) => b.id.equals(id) & b.isDeleted.equals(false)))
        .getSingleOrNull();
    return row != null ? _fromRow(row) : null;
  }

  /// Create a new batch.
  Future<String> createBatch(Batch batch) async {
    final id = _uuid.v4();
    final now = DateTime.now();
    await _db.into(_db.batches).insert(
          BatchesCompanion.insert(
            id: Value(id),
            name: Value(batch.name),
            subject: Value(batch.subject),
            classLevel: Value(batch.classLevel),
            scheduleDays: Value(batch.scheduleDays.join(',')),
            startTime: Value(batch.startTime),
            endTime: Value(batch.endTime),
            defaultMonthlyFee: Value(batch.defaultMonthlyFee),
            isActive: Value(batch.isActive),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    return id;
  }

  /// Update an existing batch.
  Future<void> updateBatch(Batch batch) async {
    await _db.update(_db.batches).replace(
          BatchesCompanion(
            id: Value(batch.id),
            name: Value(batch.name),
            subject: Value(batch.subject),
            classLevel: Value(batch.classLevel),
            scheduleDays: Value(batch.scheduleDays.join(',')),
            startTime: Value(batch.startTime),
            endTime: Value(batch.endTime),
            defaultMonthlyFee: Value(batch.defaultMonthlyFee),
            isActive: Value(batch.isActive),
            createdAt: Value(batch.createdAt),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  /// Soft-delete a batch (archive).
  Future<void> archiveBatch(String id) async {
    await _db.update(_db.batches).replace(
          BatchesCompanion(
            id: Value(id),
            name: Value(''), // placeholder, not used
            subject: const Value(null),
            classLevel: const Value(null),
            scheduleDays: const Value(''),
            startTime: const Value(null),
            endTime: const Value(null),
            defaultMonthlyFee: const Value(0),
            isActive: const Value(false),
            createdAt: const Value(null),
            updatedAt: Value(DateTime.now()),
            isDeleted: Value(true),
          ),
        );
  }

  /// Restore an archived batch.
  Future<void> restoreBatch(String id) async {
    await _db.update(_db.batches).replace(
          BatchesCompanion(
            id: Value(id),
            name: Value(''),
            subject: const Value(null),
            classLevel: const Value(null),
            scheduleDays: const Value(''),
            startTime: const Value(null),
            endTime: const Value(null),
            defaultMonthlyFee: const Value(0),
            isActive: const Value(true),
            createdAt: const Value(null),
            updatedAt: Value(DateTime.now()),
            isDeleted: Value(false),
          ),
        );
  }

  Batch _fromRow(Batch row) => Batch(
        id: row.id,
        name: row.name,
        subject: row.subject,
        classLevel: row.classLevel,
        scheduleDays: (row.scheduleDays ?? '').split(',').where((e) => e.isNotEmpty).toList(),
        startTime: row.startTime,
        endTime: row.endTime,
        defaultMonthlyFee: row.defaultMonthlyFee,
        isActive: row.isActive,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
      );
}
