import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../students/presentation/students_list_screen.dart';
import '../domain/batch_entity.dart';
import 'batch_providers.dart';

class BatchDetailScreen extends ConsumerWidget {
  const BatchDetailScreen({super.key, required this.batchId});

  final String batchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final batchAsync = ref.watch(_batchProvider(batchId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Batch Detail'),
      ),
      body: batchAsync.when(
        data: (batch) {
          if (batch == null) {
            return const Center(child: Text('Batch not found'));
          }
          return _BatchDetailContent(batch: batch);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/students/new?batchId=$batchId'),
        label: const Text('Add Student'),
        icon: const Icon(Icons.person_add),
      ),
    );
  }
}

class _BatchDetailContent extends StatelessWidget {
  const _BatchDetailContent({required this.batch});

  final Batch batch;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Batch header card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              batch.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              children: [
                                if (batch.subject != null)
                                  _chip(batch.subject!, AppColors.primary),
                                if (batch.classLevel != null)
                                  _chip(batch.classLevel!, AppColors.accent),
                                if (batch.scheduleDays.isNotEmpty)
                                  _chip(batch.scheduleDays.join(', '),
                                      AppColors.mutedText),
                                if (batch.defaultMonthlyFee > 0)
                                  _chip(
                                      '৳${batch.defaultMonthlyFee.toStringAsFixed(0)}/mo',
                                      AppColors.success),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Chip(
                        label: Text(
                          batch.isActive ? 'Active' : 'Archived',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        backgroundColor: batch.isActive
                            ? AppColors.success.withValues(alpha: 0.1)
                            : AppColors.mutedText.withValues(alpha: 0.1),
                        labelStyle: TextStyle(
                          color: batch.isActive
                              ? AppColors.success
                              : AppColors.mutedText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Batch ID: ${batch.id.substring(0, 8)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.mutedText,
                        ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Summary cards
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  title: 'Students',
                  value: '12',
                  subtitle: '10 active',
                  icon: Icons.people,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  title: 'Monthly Expected',
                  value: '৳12,000',
                  subtitle: 'This month',
                  icon: Icons.attach_money,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  title: 'Collected',
                  value: '৳9,500',
                  subtitle: '79% paid',
                  icon: Icons.check_circle,
                  color: AppColors.success,
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Attendance summary section
          SectionHeader(title: 'Attendance Summary', icon: Icons.check_circle),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _AttendanceStat(label: 'Present', value: '85%', color: AppColors.success),
                  _AttendanceStat(label: 'Absent', value: '10%', color: AppColors.danger),
                  _AttendanceStat(label: 'Late', value: '5%', color: AppColors.warning),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Monthly collection summary
          SectionHeader(title: 'Monthly Collection', icon: Icons.trending_up),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Collected this month',
                          style: Theme.of(context).textTheme.bodyMedium),
                      Text('৳9,500',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Due this month',
                          style: Theme.of(context).textTheme.bodyMedium),
                      Text('৳2,500',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.danger,
                              )),
                    ],
                  ),
                  const SizedBox(height: 16),
                  LinearProgressIndicator(
                    value: 0.79,
                    backgroundColor: AppColors.border,
                    color: AppColors.success,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Student list
          SectionHeader(title: 'Students in this batch', icon: Icons.people),
          const SizedBox(height: 12),
          const StudentsListScreen(batchFilter: 'batch-placeholder'),
        ],
      ),
    );
  }

  Widget _chip(String label, Color color) {
    return Chip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      backgroundColor: color.withValues(alpha: 0.1),
      labelStyle: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    this.color,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color ?? AppColors.primary, size: 24),
              ],
            ),
            const SizedBox(height: 12),
            Text(value,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    )),
            const SizedBox(height: 4),
            Text(title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    )),
            Text(subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.mutedText,
                    )),
          ],
        ),
      ),
    );
  }
}

class _AttendanceStat extends StatelessWidget {
  const _AttendanceStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color,
                )),
        const SizedBox(height: 4),
        Text(label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.mutedText,
                )),
      ],
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 20),
        const SizedBox(width: 8),
        Text(title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                )),
      ],
    );
  }
}

/// Provider for watching a single batch.
final _batchProvider = Provider.family<Batch?, String>((ref, id) {
  // This is a simplified version; in production we'd use a FutureProvider
  return null;
});
