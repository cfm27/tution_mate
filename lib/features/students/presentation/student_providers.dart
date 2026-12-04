import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../data/student_repository.dart';
import '../domain/student_entity.dart';

/// Provider for student repository.
final studentRepositoryProvider = Provider<StudentRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return StudentRepository(db);
});

/// Provider for watching all students.
final studentsProvider = StreamProvider<List<Student>>((ref) {
  final repo = ref.watch(studentRepositoryProvider);
  return repo.watchStudents();
});

/// Provider for watching students in a specific batch.
final studentsInBatchProvider =
    StreamProvider.family<List<Student>, String>((ref, batchId) {
  final repo = ref.watch(studentRepositoryProvider);
  return repo.watchStudents(batchId: batchId);
});

/// Notifier for student list filters and search.
class StudentListFiltersNotifier extends StateNotifier<_StudentListFilters> {
  StudentListFiltersNotifier() : super(const _StudentListFilters());

  void setSearch(String query) {
    state = state.copyWith(search: query);
  }

  void setStatusFilter(String status) {
    state = state.copyWith(statusFilter: status);
  }

  void setBatchFilter(String? batchId) {
    state = state.copyWith(batchFilter: batchId);
  }

  void setSort(String sort) {
    state = state.copyWith(sortBy: sort);
  }

  void toggleSelection(String studentId) {
    final selected = Set<String>.from(state.selectedIds);
    if (selected.contains(studentId)) {
      selected.remove(studentId);
    } else {
      selected.add(studentId);
    }
    state = state.copyWith(selectedIds: selected);
  }

  void selectAll(List<String> ids) {
    state = state.copyWith(selectedIds: ids.toSet());
  }

  void clearSelection() {
    state = state.copyWith(selectedIds: {});
  }
}

class _StudentListFilters {
  final String search;
  final String statusFilter; // 'all' | 'active' | 'paused' | 'left'
  final String? batchFilter;
  final String sortBy; // 'name' | 'due' | 'joined'
  final Set<String> selectedIds;

  const _StudentListFilters({
    this.search = '',
    this.statusFilter = 'all',
    this.batchFilter,
    this.sortBy = 'name',
    this.selectedIds = const {},
  });

  _StudentListFilters copyWith({
    String? search,
    String? statusFilter,
    String? batchFilter,
    String? sortBy,
    Set<String>? selectedIds,
  }) {
    return _StudentListFilters(
      search: search ?? this.search,
      statusFilter: statusFilter ?? this.statusFilter,
      batchFilter: batchFilter ?? this.batchFilter,
      sortBy: sortBy ?? this.sortBy,
      selectedIds: selectedIds ?? this.selectedIds,
    );
  }
}

final studentListFiltersProvider =
    StateNotifierProvider<StudentListFiltersNotifier, _StudentListFilters>(
  (ref) => StudentListFiltersNotifier(),
);

/// Filtered and sorted students.
final filteredStudentsProvider = Provider<List<Student>>((ref) {
  final studentsAsync = ref.watch(studentsProvider);
  final filters = ref.watch(studentListFiltersProvider);

  return studentsAsync.when(
    data: (students) {
      var result = students.where((s) {
        final matchesSearch = s.name.toLowerCase().contains(
              filters.search.toLowerCase(),
            ) ||
            (s.guardianName?.toLowerCase().contains(
                  filters.search.toLowerCase(),
                ) ??
                false);
        final matchesStatus = filters.statusFilter == 'all' ||
            s.status == filters.statusFilter;
        return matchesSearch && matchesStatus;
      }).toList();

      // Sort
      result.sort((a, b) {
        switch (filters.sortBy) {
          case 'name':
            return a.name.compareTo(b.name);
          case 'joined':
            return (a.joinedOn ?? DateTime.now())
                .compareTo(b.joinedOn ?? DateTime.now());
          default:
            return 0;
        }
      });

      return result;
    },
    loading: () => [],
    error: (_, __) => [],
  );
});
