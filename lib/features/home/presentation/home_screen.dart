import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/ui/components.dart';
import '../../fees/presentation/record_payment_sheet.dart';
import '../../reminders/presentation/smart_reminder_list_screen.dart'
    show OverdueStudent;
import '../domain/report_entities.dart';
import 'report_providers.dart';

/// Home dashboard: 5-second glance at everything important.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    _showCoachMarks();
  }

  Future<void> _showCoachMarks() async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    await showCoachMark(
      context,
      key: 'home_welcome',
      message: 'Welcome to your dashboard! This shows your key metrics at a glance. Pull down to refresh.',
      targetKey: GlobalKey(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final overdueAsync = ref.watch(overdueStudentsProvider);
    final todayClassesAsync = ref.watch(todayClassesProvider);
    final recentPaymentsAsync = ref.watch(recentPaymentsProvider);
    final monthlyIncomeAsync = ref.watch(monthlyIncomeProvider);

    return AppPage(
      appBar: AppBar(
        title: const Text('Tuition Mate'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => context.go('/more'),
            tooltip: 'Settings',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => const RecordPaymentSheet(),
          );
        },
        label: const Text('Record Payment'),
        icon: const Icon(Icons.payment),
      ),
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(dashboardSummaryProvider);
          ref.invalidate(overdueStudentsProvider);
          ref.invalidate(todayClassesProvider);
          ref.invalidate(recentPaymentsProvider);
          ref.invalidate(monthlyIncomeProvider);
        },
        child: CustomScrollView(
          slivers: [
            // Greeting
            SliverToBoxAdapter(
              child: _GreetingHeader(),
            ),

            // Hero card
            SliverToBoxAdapter(
              child: summaryAsync.when(
                data: (summary) => _HeroCard(summary: summary),
                loading: () => _HeroCardSkeleton(),
                error: (e, _) => _ErrorCard(error: e.toString()),
              ),
            ),

            // Quick actions
            SliverToBoxAdapter(
              child: _QuickActions(),
            ),

            // Needs attention
            SliverToBoxAdapter(
              child: SectionHeader(
                title: 'Needs Attention',
                subtitle: 'Overdue students',
                action: TextButton(
                  onPressed: () => context.go('/reminders'),
                  child: const Text('View All'),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: overdueAsync.when(
                data: (students) => _OverdueList(students: students),
                loading: () => const _OverdueListSkeleton(),
                error: (e, _) => _ErrorCard(error: e.toString()),
              ),
            ),

            // Today's classes
            SliverToBoxAdapter(
              child: SectionHeader(
                title: "Today's Classes",
                subtitle: DateFormat('EEEE, MMM d').format(DateTime.now()),
                action: TextButton(
                  onPressed: () => context.go('/attendance'),
                  child: const Text('Take Attendance'),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: todayClassesAsync.when(
                data: (classes) => _TodayClassesList(classes: classes),
                loading: () => const _TodayClassesSkeleton(),
                error: (e, _) => _ErrorCard(error: e.toString()),
              ),
            ),

            // Recent payments
            SliverToBoxAdapter(
              child: SectionHeader(
                title: 'Recent Payments',
                action: TextButton(
                  onPressed: () => context.go('/fees'),
                  child: const Text('View All'),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: recentPaymentsAsync.when(
                data: (payments) => _RecentPaymentsList(payments: payments),
                loading: () => const _RecentPaymentsSkeleton(),
                error: (e, _) => _ErrorCard(error: e.toString()),
              ),
            ),

            // 6-month income chart
            SliverToBoxAdapter(
              child: SectionHeader(
                title: 'Income (6 Months)',
                action: TextButton(
                  onPressed: () => context.go('/reports'),
                  child: const Text('View Reports'),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: monthlyIncomeAsync.when(
                data: (income) => _IncomeChart(income: income),
                loading: () => const _IncomeChartSkeleton(),
                error: (e, _) => _ErrorCard(error: e.toString()),
              ),
            ),

            // Bottom padding for FAB
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }
}

/// Greeting with teacher name and date.
class _GreetingHeader extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // TODO: Load teacher name from profile
    const teacherName = 'Teacher';
    final now = DateTime.now();
    final hour = now.hour;
    final greeting = hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';

    return Padding(
      padding: kPagePadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$greeting, $teacherName',
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            DateFormat('EEEE, MMMM d, yyyy').format(now),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.mutedText,
                ),
          ),
        ],
      ),
    );
  }
}

/// Hero card: Collected vs Expected with progress ring.
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.lg),
      padding: const EdgeInsets.all(AppSpacing.lg),
      color: null, // Use gradient via container
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.primary, AppColors.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppRadii.card),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            // Progress ring
            SizedBox(
              width: 90,
              height: 90,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 90,
                    height: 90,
                    child: CircularProgressIndicator(
                      value: summary.collectionRate,
                      strokeWidth: 10,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      color: Colors.white,
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${(summary.collectionRate * 100).toStringAsFixed(0)}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Collected',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.lg),

            // Stats
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _HeroStatRow(
                    label: 'Expected',
                    value: '৳${summary.expected.toStringAsFixed(0)}',
                    color: Colors.white,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _HeroStatRow(
                    label: 'Collected',
                    value: '৳${summary.collected.toStringAsFixed(0)}',
                    color: Colors.white,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _HeroStatRow(
                    label: 'Pending',
                    value: '৳${summary.pending.toStringAsFixed(0)}',
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _HeroStatRow extends StatelessWidget {
  const _HeroStatRow({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: color.withValues(alpha: 0.8), fontSize: 13)),
        Text(value, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _HeroCardSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.lg),
      height: 160,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.border,
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
      ),
    );
  }
}

/// Quick actions row.
class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(child: _QuickActionTile(
            icon: Icons.payment,
            label: 'Record Payment',
            color: AppColors.primary,
            onTap: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => const RecordPaymentSheet(),
              );
            },
          )),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: _QuickActionTile(
            icon: Icons.person_add,
            label: 'Add Student',
            color: AppColors.accent,
            onTap: () => context.go('/students/new'),
          )),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: _QuickActionTile(
            icon: Icons.check_circle,
            label: 'Take Attendance',
            color: AppColors.success,
            onTap: () => context.go('/attendance'),
          )),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: _QuickActionTile(
            icon: Icons.notifications,
            label: 'Send Reminders',
            color: AppColors.warning,
            onTap: () => context.go('/reminders'),
          )),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.button),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppRadii.button),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: AppSpacing.sm),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Section header with optional action.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.lg, AppSpacing.md, AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  )),
              if (subtitle != null)
                Text(subtitle!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.mutedText,
                        )),
            ],
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

/// Overdue students list.
class _OverdueList extends StatelessWidget {
  const _OverdueList({required this.students});

  final List<OverdueStudent> students;

  @override
  Widget build(BuildContext context) {
    if (students.isEmpty) {
      return AppCard(
        margin: const EdgeInsets.all(AppSpacing.md),
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            Icon(Icons.check_circle, size: 48, color: AppColors.success),
            const SizedBox(height: AppSpacing.md),
            Text('All caught up!',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            Text('No overdue students',
                style: TextStyle(color: AppColors.mutedText)),
          ],
        ),
      );
    }

    return Column(
      children: students.map((s) => _OverdueTile(student: s)).toList(),
    );
  }
}

class _OverdueTile extends StatelessWidget {
  const _OverdueTile({required this.student});

  final OverdueStudent student;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: student.urgencyColor.withValues(alpha: 0.1),
          child: Text(
            '${student.overdueDays}d',
            style: TextStyle(
              color: student.urgencyColor,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
        title: Text(student.studentName, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('৳${student.amountDue.toStringAsFixed(0)} · ${student.batchName}',
                style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
            Text(
              student.lastRemindedLabel,
              style: TextStyle(
                color: student.lastRemindedAt != null ? AppColors.warning : AppColors.mutedText,
                fontSize: 11,
              ),
            ),
          ],
        ),
        trailing: SizedBox(
          width: 80,
          child: ElevatedButton.icon(
            onPressed: () async {
              final phone = student.guardianPhone.replaceAll(RegExp(r'[^0-9]'), '');
              final message = 'Hi ${student.guardianName}, gentle reminder that ${student.studentName}\'s fee of ৳${student.amountDue.toStringAsFixed(0)} for ${student.dueDate.toLocal().toString().split(' ')[0]} is overdue. Please pay at your convenience. Thank you!';
              final url = 'https://wa.me/$phone?text=${Uri.encodeComponent(message)}';
              if (await canLaunchUrl(Uri.parse(url))) {
                await launchUrl(Uri.parse(url));
              }
            },
            icon: const Icon(Icons.send, size: 16),
            label: const Text('Remind'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(80, 40),
            ),
          ),
        ),
      ),
    );
  }
}

class _OverdueListSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(3, (i) => AppCard(
        margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
        child: const SizedBox(height: 72),
      )),
    );
  }
}

/// Today's classes list.
class _TodayClassesList extends StatelessWidget {
  const _TodayClassesList({required this.classes});

  final List<TodayClass> classes;

  @override
  Widget build(BuildContext context) {
    if (classes.isEmpty) {
      return AppCard(
        margin: const EdgeInsets.all(AppSpacing.md),
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            Icon(Icons.event_available, size: 48, color: AppColors.mutedText),
            const SizedBox(height: AppSpacing.md),
            Text('No classes today',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            Text('Enjoy your day off!',
                style: TextStyle(color: AppColors.mutedText)),
          ],
        ),
      );
    }

    return Column(
      children: classes.map((c) => _TodayClassTile(cls: c)).toList(),
    );
  }
}

class _TodayClassTile extends StatelessWidget {
  const _TodayClassTile({required this.cls});

  final TodayClass cls;

  @override
  Widget build(BuildContext context) {
    final isTaken = cls.attendanceTaken > 0;

    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isTaken ? AppColors.success.withValues(alpha: 0.1) : AppColors.primary.withValues(alpha: 0.1),
          child: Icon(
            isTaken ? Icons.check_circle : Icons.schedule,
            color: isTaken ? AppColors.success : AppColors.primary,
          ),
        ),
        title: Text(cls.batchName, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${cls.subject} · ${cls.classLevel}', style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
            Text('${cls.timeRange} · ${cls.totalStudents} students',
                style: TextStyle(color: AppColors.mutedText, fontSize: 11)),
          ],
        ),
        trailing: SizedBox(
          width: 80,
          child: ElevatedButton(
            onPressed: () => context.go('/attendance?batchId=${cls.batchId}'),
            style: ElevatedButton.styleFrom(
              backgroundColor: isTaken ? AppColors.success : AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size(80, 40),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            child: Text(isTaken ? 'View' : 'Take'),
          ),
        ),
      ),
    );
  }
}

class _TodayClassesSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(2, (i) => AppCard(
        margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
        child: const SizedBox(height: 72),
      )),
    );
  }
}

/// Recent payments feed.
class _RecentPaymentsList extends StatelessWidget {
  const _RecentPaymentsList({required this.payments});

  final List<RecentPayment> payments;

  @override
  Widget build(BuildContext context) {
    if (payments.isEmpty) {
      return AppCard(
        margin: const EdgeInsets.all(AppSpacing.md),
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            Icon(Icons.receipt_long, size: 48, color: AppColors.mutedText),
            const SizedBox(height: AppSpacing.md),
            Text('No recent payments',
                style: Theme.of(context).textTheme.titleLarge),
          ],
        ),
      );
    }

    return Column(
      children: payments.map((p) => _PaymentTile(payment: p)).toList(),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({required this.payment});

  final RecentPayment payment;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.success.withValues(alpha: 0.1),
          child: const Icon(Icons.payment, color: AppColors.success, size: 20),
        ),
        title: Text(payment.studentName, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${payment.method.toUpperCase()} · ${payment.batchName}',
                style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
            Text(
              'Receipt: ${payment.receiptNo}',
              style: TextStyle(fontSize: 11, color: AppColors.mutedText),
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '৳${payment.amount.toStringAsFixed(0)}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.success,
              ),
            ),
            Text(
              DateFormat('dd MMM, HH:mm').format(payment.paidOn),
              style: TextStyle(fontSize: 11, color: AppColors.mutedText),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentPaymentsSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(3, (i) => AppCard(
        margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
        child: const SizedBox(height: 72),
      )),
    );
  }
}

/// 6-month income bar chart.
class _IncomeChart extends StatelessWidget {
  const _IncomeChart({required this.income});

  final List<MonthlyIncome> income;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.all(AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Collected vs Expected',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  )),
          const SizedBox(height: AppSpacing.lg),
          Expanded(
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: _maxY(),
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final data = income[group.x];
                      return BarTooltipItem(
                        '${data.period}\nCollected: ৳${data.amount.toStringAsFixed(0)}\nExpected: ৳${data.expected.toStringAsFixed(0)}',
                        const TextStyle(color: Colors.white, fontSize: 11),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() >= income.length) return const Text('');
                        final period = income[value.toInt()].period;
                        final parts = period.split('-');
                        final month = int.parse(parts[1]);
                        const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
                        return Text(months[month - 1], style: const TextStyle(fontSize: 11));
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        if (value == 0) return const Text('0');
                        if (value >= 1000000) return Text('${(value / 1000000).toStringAsFixed(1)}M', style: const TextStyle(fontSize: 10));
                        if (value >= 1000) return Text('${(value / 1000).toStringAsFixed(0)}k', style: const TextStyle(fontSize: 10));
                        return Text(value.toInt().toString(), style: const TextStyle(fontSize: 10));
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: income.asMap().entries.map((entry) {
                  final i = entry.key;
                  final data = entry.value;
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: data.expected,
                        color: AppColors.primary.withValues(alpha: 0.3),
                        width: 14,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      BarChartRodData(
                        toY: data.amount,
                        color: AppColors.success,
                        width: 14,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                    barsSpace: 4,
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _maxY() {
    double max = 0;
    for (final d in income) {
      max = max < d.expected ? d.expected : max;
    }
    return (max * 1.2).ceilToDouble();
  }
}

class _IncomeChartSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.all(AppSpacing.md),
      height: 250,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.border,
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
      ),
    );
  }
}

/// Error card.
class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.error});

  final String error;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.error, color: AppColors.danger),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text('Error: $error', style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );
  }
}
