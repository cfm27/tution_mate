import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../data/batch_repository.dart';
import '../domain/batch_entity.dart';

/// Provider for batch repository.
final batchRepositoryProvider = Provider<BatchRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return BatchRepository(db);
});

/// Provider for watching all batches.
final batchesProvider = StreamProvider<List<Batch>>((ref) {
  final repo = ref.watch(batchRepositoryProvider);
  return repo.watchBatches();
});

/// Provider for watching active batches only.
final activeBatchesProvider = StreamProvider<List<Batch>>((ref) {
  final repo = ref.watch(batchRepositoryProvider);
  return repo.watchBatches(isActive: true);
});

/// Notifier for batch create/edit state.
class BatchFormNotifier extends StateNotifier<Batch?> {
  BatchFormNotifier(this._repo) : super(null);

  final BatchRepository _repo;

  void load(Batch? batch) {
    state = batch;
  }

  Future<void> save({
    required String name,
    String? subject,
    String? classLevel,
    required List<String> scheduleDays,
    String? startTime,
    String? endTime,
    required double defaultMonthlyFee,
    required bool isActive,
  }) async {
    final now = DateTime.now();
    if (state != null) {
      await _repo.updateBatch(
        state!.copyWith(
          name: name,
          subject: subject,
          classLevel: classLevel,
          scheduleDays: scheduleDays,
          startTime: startTime,
          endTime: endTime,
          defaultMonthlyFee: defaultMonthlyFee,
          isActive: isActive,
          updatedAt: now,
        ),
      );
    } else {
      await _repo.createBatch(
        Batch(
          id: '',
          name: name,
          subject: subject,
          classLevel: classLevel,
          scheduleDays: scheduleDays,
          startTime: startTime,
          endTime: endTime,
          defaultMonthlyFee: defaultMonthlyFee,
          isActive: isActive,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  }

  Future<void> archive(String id) => _repo.archiveBatch(id);

  Future<void> restore(String id) => _repo.restoreBatch(id);
}

final batchFormProvider = StateNotifierProvider<BatchFormNotifier, Batch?>((ref) {
  final repo = ref.watch(batchRepositoryProvider);
  return BatchFormNotifier(repo);
});
