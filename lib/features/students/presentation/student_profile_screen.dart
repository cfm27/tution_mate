import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../data/student_repository.dart';
import '../domain/student_entity.dart';
import 'student_providers.dart';

/// Student profile screen with Overview, Fees, Attendance, Notes tabs.
class StudentProfileScreen extends ConsumerStatefulWidget {
  const StudentProfileScreen({super.key, required this.studentId});

  final String studentId;

  @override
  ConsumerState<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends ConsumerState<StudentProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DefaultTabController(
        length: 4,
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              SliverOverlapAbsorber(
                handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
                sliver: SliverAppBar(
                  expandedHeight: 260,
                  pinned: true,
                  flexibleSpace: FlexibleSpaceBar(
                    title: const Text('Student Profile'),
                    background: Consumer(
                      builder: (context, ref, _) {
                        final studentAsync = ref.watch(_studentProvider(widget.studentId));
                        return studentAsync.when(
                          data: (student) {
                            if (student == null) {
                              return const Center(child: Text('Not found'));
                            }
                            return _ProfileHeader(student: student);
                          },
                          loading: () => const Center(child: CircularProgressIndicator()),
                          error: (e, _) => Center(child: Text('Error: $e')),
                        );
                      },
                    ),
                  ),
                  bottom: const TabBar(
                    tabs: [
                      Tab(icon: Icon(Icons.overview), text: 'Overview'),
                      Tab(icon: Icon(Icons.receipt_long), text: 'Fees'),
                      Tab(icon: Icon(Icons.check_circle), text: 'Attendance'),
                      Tab(icon: Icon(Icons.note), text: 'Notes'),
                    ],
                  ),
                ),
              ),
            ];
          },
          body: const TabBarView(
            children: [
              _OverviewTab(),
              _FeesTab(),
              _AttendanceTab(),
              _NotesTab(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.student});

  final Student student;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Photo
          CircleAvatar(
            radius: 48,
            backgroundImage: student.photoPath != null
                ? FileImage(File(student.photoPath!))
                : null,
            child: student.photoPath == null
                ? Text(
                    student.initials,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 16),

          // Name
          Text(
            student.name,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),

          // Class + status
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (student.classLevel != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    student.classLevel!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
              const SizedBox(width: 8),
              _StatusChip(status: student.status),
            ],
          ),
          const SizedBox(height: 20),

          // Contact buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ContactButton(
                icon: Icons.call,
                label: 'Call',
                onTap: () => _launchPhone(student.displayPhone),
                enabled: student.displayPhone.isNotEmpty,
              ),
              _ContactButton(
                icon: Icons.message,
                label: 'WhatsApp',
                onTap: () => _launchWhatsApp(student.displayPhone),
                enabled: student.displayPhone.isNotEmpty,
              ),
              _ContactButton(
                icon: Icons.sms,
                label: 'SMS',
                onTap: () => _launchSMS(student.displayPhone),
                enabled: student.displayPhone.isNotEmpty,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _launchPhone(String phone) async {
    if (phone.isEmpty) return;
    final url = 'tel:$phone';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    }
  }

  void _launchWhatsApp(String phone) async {
    if (phone.isEmpty) return;
    final url = 'https://wa.me/$phone';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    }
  }

  void _launchSMS(String phone) async {
    if (phone.isEmpty) return;
    final url = 'sms:$phone';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    }
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final data = switch (status) {
      'active' => const _ChipData('Active', AppColors.success),
      'paused' => const _ChipData('Paused', AppColors.warning),
      'left' => const _ChipData('Left', AppColors.mutedText),
      _ => const _ChipData('Unknown', AppColors.mutedText),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: data.color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        data.label,
        style: TextStyle(
          color: data.color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _ChipData {
  const _ChipData(this.label, this.color);
  final String label;
  final Color color;
}

class _ContactButton extends StatelessWidget {
  const _ContactButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.enabled,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: enabled
                ? AppColors.primary.withValues(alpha: 0.15)
                : AppColors.border,
            borderRadius: BorderRadius.circular(14),
          ),
          child: IconButton(
            icon: Icon(icon, color: enabled ? AppColors.primary : AppColors.mutedText, size: 24),
            onPressed: enabled ? onTap : null,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            color: enabled ? AppColors.primary : AppColors.mutedText,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Provider for a single student.
final _studentProvider = Provider.family<Student?, String>((ref, id) {
  return null;
});

// ============================================================================
// Tab contents (placeholder data — replace with real DB queries)
// ============================================================================

class _OverviewTab extends ConsumerWidget {
  const _OverviewTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const _OverviewContent();
  }
}

class _OverviewContent extends StatelessWidget {
  const _OverviewContent();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Key metrics
          Row(
            children: [
              Expanded(child: _MetricCard(title: 'Total Paid', value: '৳12,500', icon: Icons.check_circle, color: AppColors.success)),
              const SizedBox(width: 12),
              Expanded(child: _MetricCard(title: 'Total Due', value: '৳2,000', icon: Icons.pending, color: AppColors.danger)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _MetricCard(title: 'Last Payment', value: '15 Oct', icon: Icons.access_time, color: AppColors.primary)),
              Expanded(child: _MetricCard(title: 'Next Due', value: '01 Nov', icon: Icons.event, color: AppColors.warning)),
            ],
          ),

          const SizedBox(height: 24),

          // Record Payment button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.payment),
              label: const Text('Record Payment', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
            ),
          ),

          const SizedBox(height: 24),

          // 6-month payment history chart
          SectionHeader(title: 'Payment History (6 Months)', icon: Icons.bar_chart),
          const SizedBox(height: 12),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 5000,
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        const labels = ['Aug', 'Sep', 'Oct', 'Nov', 'Dec', 'Jan'];
                        return Text(labels[value.toInt() % 6], style: const TextStyle(fontSize: 11));
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(6, (i) {
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: 3000 + (i * 500.0),
                        color: AppColors.primary,
                        width: 16,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Recent payments list
          SectionHeader(title: 'Recent Payments', icon: Icons.history),
          const SizedBox(height: 12),
          ...List.generate(3, (i) => _PaymentRow(
            date: '2024-1${i + 1}',
            amount: '৳2,500',
            method: 'bKash',
            status: 'Paid',
          )),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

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
                Icon(icon, color: color, size: 20),
              ],
            ),
            const SizedBox(height: 8),
            Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(title, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.mutedText)),
          ],
        ),
      ),
    );
  }
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({required this.date, required this.amount, required this.method, required this.status});

  final String date;
  final String amount;
  final String method;
  final String status;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: AppColors.primary.withValues(alpha: 0.1),
        child: const Icon(Icons.payment, color: AppColors.primary),
      ),
      title: Text(date),
      subtitle: Text(method),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(amount, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(status, style: TextStyle(fontSize: 11, color: AppColors.success, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _FeesTab extends StatelessWidget {
  const _FeesTab();

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('Fees tab coming soon'));
  }
}

class _AttendanceTab extends StatelessWidget {
  const _AttendanceTab();

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('Attendance tab coming soon'));
  }
}

class _NotesTab extends StatelessWidget {
  const _NotesTab();

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('Notes tab coming soon'));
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
        Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      ],
    );
  }
}
