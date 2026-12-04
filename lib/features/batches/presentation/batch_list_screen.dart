import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../onboarding/l10n/app_localizations.dart';
import '../data/batch_repository.dart';
import '../domain/batch_entity.dart';
import 'batch_providers.dart';

class BatchListScreen extends ConsumerWidget {
  const BatchListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final batchesAsync = ref.watch(batchesProvider);
    final searchQuery = ref.watch(_searchQueryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Batches'),
      ),
      body: Column(
        children: [
          // Sticky search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search batches',
                prefixIcon: const Icon(Icons.search),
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
              onChanged: (v) => ref.read(_searchQueryProvider.notifier).state = v,
            ),
          ),

          // Filter chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FilterChipGroup(
              selected: ref.watch(_batchFilterProvider),
              onChanged: (v) => ref.read(_batchFilterProvider.notifier).state = v,
            ),
          ),

          const SizedBox(height: 12),

          // List
          Expanded(
            child: batchesAsync.when(
              data: (batches) {
                final query = searchQuery.toLowerCase();
                final filter = ref.watch(_batchFilterProvider);
                final filtered = batches.where((b) {
                  final matchesSearch =
                      b.name.toLowerCase().contains(query) ||
                      (b.subject?.toLowerCase().contains(query) ?? false);
                  final matchesFilter = switch (filter) {
                    'active' => b.isActive,
                    'archived' => !b.isActive,
                    _ => true,
                  };
                  return matchesSearch && matchesFilter;
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          filter == 'archived'
                              ? Icons.archive
                              : Icons.groups,
                          size: 64,
                          color: AppColors.mutedText,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          filter == 'archived'
                              ? 'No archived batches'
                              : 'No batches yet',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (filter != 'archived') ...[
                          const SizedBox(height: 8),
                          Text(
                            'Tap "+" to create your first batch',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: AppColors.mutedText),
                          ),
                        ],
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, i) {
                    final batch = filtered[i];
                    return _BatchListItem(batch: batch);
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.go('/batches/new'),
        child: const Icon(Icons.add),
      ),
    );
  }
}

/// Individual batch row.
class _BatchListItem extends ConsumerWidget {
  const _BatchListItem({required this.batch});

  final Batch batch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dismissible(
      key: ValueKey(batch.id),
      background: _buildBackground(true),
      secondaryBackground: _buildBackground(false),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.endToStart) {
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Archive batch?'),
              content: const Text(
                'Archiving hides this batch but keeps student history.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.danger,
                  ),
                  child: const Text('Archive'),
                ),
              ],
            ),
          );
          if (confirmed == true) {
            ref.read(batchFormProvider.notifier).archive(batch.id);
          }
          return confirmed;
        }
        return false;
      },
      onDismissed: (_) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Batch archived'),
            action: SnackBarAction(label: 'Undo'),
          ),
        );
      },
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withValues(alpha: 0.1),
          child: Text(
            batch.name.isNotEmpty ? batch.name[0].toUpperCase() : '?',
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        title: Text(
          batch.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          [
            if (batch.subject != null) batch.subject,
            if (batch.classLevel != null) batch.classLevel,
            if (batch.scheduleDays.isNotEmpty)
              batch.scheduleDays.join(', '),
            if (batch.defaultMonthlyFee > 0)
              '৳${batch.defaultMonthlyFee.toStringAsFixed(0)}/mo',
          ].where((e) => e.isNotEmpty).join('  •  '),
          style: TextStyle(color: AppColors.mutedText),
        ),
        trailing: Chip(
          label: Text(
            batch.isActive ? 'Active' : 'Archived',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
          backgroundColor: batch.isActive
              ? AppColors.success.withValues(alpha: 0.1)
              : AppColors.mutedText.withValues(alpha: 0.1),
          labelStyle: TextStyle(
            color: batch.isActive ? AppColors.success : AppColors.mutedText,
          ),
        ),
        onTap: () => context.go('/batches/${batch.id}'),
      ),
    );
  }

  Widget _buildBackground(bool isStart) {
    return Container(
      color: AppColors.danger,
      alignment: isStart ? Alignment.centerLeft : Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Icon(
        Icons.archive,
        color: Colors.white,
      ),
    );
  }
}

/// Filter chip group for active/archived/all.
class FilterChipGroup extends StatelessWidget {
  const FilterChipGroup({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final String selected;
    final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _chip('All', 'all'),
        const SizedBox(width: 8),
        _chip('Active', 'active'),
        const SizedBox(width: 8),
        _chip('Archived', 'archived'),
      ],
    );
  }

  Widget _chip(String label, String value) {
    final isSelected = selected == value;
    return FilterChip(
      selected: isSelected,
      label: Text(label),
      onSelected: (_) => onChanged(value),
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primary.withValues(alpha: 0.1),
      checkmarkColor: AppColors.primary,
      labelStyle: TextStyle(
        color: isSelected ? AppColors.primary : AppColors.mutedText,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
      side: BorderSide(
        color: isSelected ? AppColors.primary : AppColors.border,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.button),
      ),
    );
  }
}

/// Search query provider.
final _searchQueryProvider = StateProvider<String>((ref) => '');

/// Filter provider: 'all' | 'active' | 'archived'
final _batchFilterProvider = StateProvider<String>((ref) => 'all');
