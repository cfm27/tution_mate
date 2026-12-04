import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/ui/components.dart';
import '../../onboarding/l10n/app_localizations.dart';
import '../../security/presentation/lock_screen.dart';
import '../data/student_repository.dart';
import '../domain/student_entity.dart';
import 'student_providers.dart';

/// Students list screen with search, filters, swipe actions, multi-select.
class StudentsListScreen extends ConsumerStatefulWidget {
  const StudentsListScreen({super.key, this.batchFilter});

  final String? batchFilter;

  @override
  ConsumerState<StudentsListScreen> createState() => _StudentsListScreenState();
}

class _StudentsListScreenState extends ConsumerState<StudentsListScreen> {
  bool _multiSelect = false;
  bool _showCoachMark = true;

  @override
  void initState() {
    super.initState();
    _checkCoachMark();
  }

  Future<void> _checkCoachMark() async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    if (!CoachMarkController.hasSeen('students_first_visit')) {
      await showCoachMark(
        context,
        key: 'students_first_visit',
        message: 'Welcome! Here you can manage all your students. Use search, filters, or swipe on a student for quick actions.',
        targetKey: GlobalKey(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(studentListFiltersProvider);
    final students = ref.watch(filteredStudentsProvider);

    return Scaffold(
      appBar: _multiSelect
          ? AppBar(
              title: Text('${filters.selectedIds.length} selected'),
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  ref.read(studentListFiltersProvider.notifier).clearSelection();
                  setState(() => _multiSelect = false);
                },
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.message),
                  onPressed: () => _bulkMessage(context),
                  tooltip: 'Send bulk message',
                ),
                IconButton(
                  icon: const Icon(Icons.archive),
                  onPressed: () => _bulkArchive(context),
                  tooltip: 'Bulk archive',
                ),
              ],
            )
          : AppBar(
              title: const Text('Students'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.filter_list),
                  onPressed: () => _showFilterSheet(context),
                  tooltip: 'Filter',
                ),
              ],
            ),
      body: Column(
        children: [
          // Sticky search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.sm),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search students or guardians',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: filters.search.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () =>
                            ref.read(studentListFiltersProvider.notifier).setSearch(''),
                      )
                    : null,
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.input),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.input),
                  borderSide: const BorderSide(color: AppColors.primary, width: 2),
                ),
              ),
              onChanged: (v) =>
                  ref.read(studentListFiltersProvider.notifier).setSearch(v),
            ),
          ),

          // Filter chips row (horizontal scrollable)
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              children: [
                _FilterChip(
                  label: 'All',
                  value: 'all',
                  selected: filters.statusFilter == 'all',
                  onSelected: (_) =>
                      ref.read(studentListFiltersProvider.notifier).setStatusFilter('all'),
                ),
                const SizedBox(width: AppSpacing.sm),
                _FilterChip(
                  label: 'Due',
                  value: 'due',
                  selected: filters.statusFilter == 'due',
                  onSelected: (_) =>
                      ref.read(studentListFiltersProvider.notifier).setStatusFilter('due'),
                ),
                const SizedBox(width: AppSpacing.sm),
                _FilterChip(
                  label: 'Paid',
                  value: 'paid',
                  selected: filters.statusFilter == 'paid',
                  onSelected: (_) =>
                      ref.read(studentListFiltersProvider.notifier).setStatusFilter('paid'),
                ),
                const SizedBox(width: AppSpacing.sm),
                _FilterChip(
                  label: 'Paused',
                  value: 'paused',
                  selected: filters.statusFilter == 'paused',
                  onSelected: (_) =>
                      ref.read(studentListFiltersProvider.notifier).setStatusFilter('paused'),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          // Student list
          Expanded(
            child: students.isEmpty
                ? _EmptyStudentsState(
                    multiSelect: _multiSelect,
                    onAddStudent: () => context.go('/students/new'),
                  )
                : ListView.builder(
                    itemCount: students.length,
                    itemBuilder: (context, i) {
                      final student = students[i];
                      final isSelected = filters.selectedIds.contains(student.id);
                      return _StudentListItem(
                        student: student,
                        isSelected: isSelected,
                        onTap: () {
                          if (_multiSelect) {
                            ref.read(studentListFiltersProvider.notifier).toggleSelection(student.id);
                          } else {
                            context.go('/students/${student.id}');
                          }
                        },
                        onLongPress: () {
                          setState(() => _multiSelect = true);
                          ref.read(studentListFiltersProvider.notifier).toggleSelection(student.id);
                        },
                        onCall: () => _callGuardian(student),
                        onRecordPayment: () => context.go('/fees/record?studentId=${student.id}'),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.go('/students/new'),
        tooltip: 'Add Student',
        child: const Icon(Icons.person_add),
      ),
    );
  }

  void _callGuardian(Student student) async {
    final phone = student.displayPhone;
    if (phone.isNotEmpty) {
      final url = 'tel:$phone';
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
      }
    }
  }

  void _bulkMessage(BuildContext context) {
    final count = ref.read(studentListFiltersProvider).selectedIds.length;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Sending message to $count students')),
    );
  }

  void _bulkArchive(BuildContext context) {
    final count = ref.read(studentListFiltersProvider).selectedIds.length;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Archive students?'),
        content: Text('This will archive $count selected students.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              // TODO: implement bulk archive
              Navigator.pop(context);
              ref.read(studentListFiltersProvider.notifier).clearSelection();
              setState(() => _multiSelect = false);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Filter by Status',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            ...['all', 'active', 'paused', 'left'].map((s) {
              final selected = ref.read(studentListFiltersProvider).statusFilter == s;
              return RadioListTile<String>(
                title: Text(s[0].toUpperCase() + s.substring(1)),
                value: s,
                groupValue: ref.read(studentListFiltersProvider).statusFilter,
                onChanged: (v) {
                  ref.read(studentListFiltersProvider.notifier).setStatusFilter(v!);
                  Navigator.pop(context);
                },
              );
            }).toList(),
            const Divider(),
            Text('Sort By',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            ...['name', 'joined'].map((s) {
              final selected = ref.read(studentListFiltersProvider).sortBy == s;
              return RadioListTile<String>(
                title: Text(s == 'name' ? 'Name' : 'Joined Date'),
                value: s,
                groupValue: ref.read(studentListFiltersProvider).sortBy,
                onChanged: (v) {
                  ref.read(studentListFiltersProvider.notifier).setSort(v!);
                  Navigator.pop(context);
                },
              );
            }).toList(),
          ],
        ),
      ),
    );
  }
}

/// Empty state for students list.
class _EmptyStudentsState extends StatelessWidget {
  const _EmptyStudentsState({
    required this.multiSelect,
    required this.onAddStudent,
  });

  final bool multiSelect;
  final VoidCallback onAddStudent;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              multiSelect ? Icons.close : Icons.people_outline,
              size: 80,
              color: AppColors.mutedText,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'No students found',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Tap the + button to add your first student',
              style: TextStyle(color: AppColors.mutedText),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton.icon(
              onPressed: onAddStudent,
              icon: const Icon(Icons.person_add),
              label: const Text('Add Student'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Filter chip pill.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final String value;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      selected: selected,
      label: Text(label),
      onSelected: onSelected,
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primary.withValues(alpha: 0.1),
      checkmarkColor: AppColors.primary,
      labelStyle: TextStyle(
        color: selected ? AppColors.primary : AppColors.mutedText,
        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
      ),
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.border,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.button),
      ),
    );
  }
}

/// Individual student row with swipe actions.
class _StudentListItem extends StatelessWidget {
  const _StudentListItem({
    required this.student,
    required this.isSelected,
    required this.onTap,
    required this.onLongPress,
    required this.onCall,
    required this.onRecordPayment,
  });

  final Student student;
  final boolean isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onCall;
  final VoidCallback onRecordPayment;

  @override
  Widget build(BuildContext context) {
    return SwipeableListTile(
      startAction: const Icon(Icons.call, color: Colors.white),
      endAction: const Icon(Icons.payment, color: Colors.white),
      onStartAction: onCall,
      onEndAction: onRecordPayment,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          color: isSelected ? AppColors.primary.withValues(alpha: 0.1) : null,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.md),
          child: Row(
            children: [
              // Avatar / initials
              AppAvatar(
                initials: student.initials,
              ),
              const SizedBox(width: AppSpacing.md),

              // Name and info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        if (student.classLevel != null)
                          _InfoChip(label: student.classLevel!),
                        if (student.classLevel != null) const SizedBox(width: AppSpacing.sm),
                        Text(
                          student.displayPhone,
                          style: TextStyle(
                            color: AppColors.mutedText,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Fee status chip
              _FeeStatusChip(status: _feeStatus(student)),

              // Selection checkbox
              if (isSelected)
                const Icon(Icons.check_circle, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _InfoChip({required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          color: AppColors.mutedText,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  FeeStatus _feeStatus(Student student) {
    // TODO: calculate from invoices/payments for current month
    return FeeStatus.due;
  }
}

// Fee status chip showing Paid/Partial/Due.
class _FeeStatusChip extends StatelessWidget {
  const _FeeStatusChip({required this.status});

  final FeeStatus status;

  @override
  Widget build(BuildContext context) {
    final data = _chipData(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: data.color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadii.button),
      ),
      child: Text(
        data.label,
        style: TextStyle(
          color: data.color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  _ChipData _chipData(FeeStatus status) {
    switch (status) {
      case FeeStatus.paid:
        return const _ChipData('Paid', AppColors.success);
      case FeeStatus.partial:
        return const _ChipData('Partial', AppColors.warning);
      case FeeStatus.due:
        return const _ChipData('Due', AppColors.danger);
      case FeeStatus.upcoming:
        return const _ChipData('Upcoming', AppColors.primary);
      case FeeStatus.none:
        return const _ChipData('None', AppColors.mutedText);
    }
  }
}

class _ChipData {
  const _ChipData(this.label, this.color);
  final String label;
  final Color color;
}
