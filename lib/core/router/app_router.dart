import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/batches/presentation/batch_detail_screen.dart';
import '../../features/batches/presentation/batch_form_screen.dart';
import '../../features/batches/presentation/batch_list_screen.dart';
import '../../features/onboarding/presentation/biometric_setup_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/onboarding/presentation/providers.dart';
import '../../features/security/presentation/lock_screen.dart';
import '../../features/security/presentation/providers.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/students/presentation/student_form_screen.dart';
import '../../features/students/presentation/student_profile_screen.dart';
import '../../features/students/presentation/students_list_screen.dart';
import '../../features/fees/presentation/fees_screen.dart';
import '../../features/fees/presentation/invoice_detail_screen.dart';
import '../../features/fees/presentation/student_ledger_screen.dart';
import '../../features/reminders/presentation/smart_reminder_list_screen.dart';
import '../../features/reminders/presentation/template_editor_screen.dart';
import '../../features/reminders/presentation/bulk_reminder_screen.dart';
import '../../features/attendance/presentation/attendance_calendar_screen.dart';
import '../../features/attendance/presentation/attendance_reports_screen.dart';
import '../../features/attendance/presentation/attendance_tracking_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';
import '../../features/more/presentation/more_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/guardian/presentation/guardian_portal.dart';
import '../../features/settings/presentation/payment_gateway_settings_screen.dart';
import '../../features/settings/presentation/profile_screen.dart';
import '../../features/settings/presentation/general_settings_screen.dart';
import '../../features/settings/presentation/receipt_settings_screen.dart';
import '../../features/settings/presentation/security_settings_screen.dart';
import '../../features/settings/presentation/notification_settings_screen.dart';
import '../../features/settings/presentation/backup_settings_screen.dart';
import '../../features/settings/presentation/import_export_screen.dart';
import '../../features/settings/presentation/privacy_screen.dart';
import '../../features/settings/presentation/help_screen.dart';

/// Router with Riverpod ref for redirect logic.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final onboardingComplete =
          ref.read(onboardingCompleteProvider).value ?? false;
      final locked = ref.read(appLockedProvider);

      if (locked) return '/lock';

      if (!onboardingComplete && state.matchedLocation != '/onboarding') {
        return '/onboarding';
      }

      if (onboardingComplete && state.matchedLocation == '/onboarding') {
        return '/';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/biometric-setup',
        builder: (context, state) => const BiometricSetupScreen(),
      ),
      GoRoute(
        path: '/lock',
        builder: (context, state) => const LockScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: HomeScreen(),
            ),
          ),
          GoRoute(
            path: '/students',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: StudentsListScreen(),
            ),
          ),
          GoRoute(
            path: '/students/new',
            builder: (context, state) => const StudentFormScreen(),
          ),
          GoRoute(
            path: '/students/:studentId',
            builder: (context, state) => StudentProfileScreen(
              studentId: state.params['studentId']!,
            ),
          ),
          GoRoute(
            path: '/batches',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: BatchListScreen(),
            ),
          ),
          GoRoute(
            path: '/batches/new',
            builder: (context, state) => const BatchFormScreen(),
          ),
          GoRoute(
            path: '/batches/:batchId',
            builder: (context, state) => BatchDetailScreen(
              batchId: state.params['batchId']!,
            ),
          ),
          GoRoute(
            path: '/batches/:batchId/edit',
            builder: (context, state) => BatchFormScreen(
              batchId: state.params['batchId']!,
            ),
          ),
          GoRoute(
            path: '/fees',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: FeesScreen(),
            ),
          ),
          GoRoute(
            path: '/fees/invoice/:invoiceId',
            builder: (context, state) => InvoiceDetailScreen(
              invoiceId: state.params['invoiceId']!,
            ),
          ),
          GoRoute(
            path: '/fees/ledger/:studentId',
            builder: (context, state) => StudentLedgerScreen(
              studentId: state.params['studentId']!,
            ),
          ),
          GoRoute(
            path: '/reminders',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SmartReminderListScreen(),
            ),
          ),
          GoRoute(
            path: '/reminders/templates/new',
            builder: (context, state) => const TemplateEditorScreen(),
          ),
          GoRoute(
            path: '/reminders/templates/:id',
            builder: (context, state) => TemplateEditorScreen(
              templateId: state.params['id'],
            ),
          ),
          GoRoute(
            path: '/reminders/bulk',
            builder: (context, state) => const BulkReminderScreen(candidates: []),
          ),
          GoRoute(
            path: '/attendance',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AttendanceTrackingScreen(),
            ),
          ),
          GoRoute(
            path: '/attendance/calendar',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AttendanceCalendarScreen(),
            ),
          ),
          GoRoute(
            path: '/attendance/reports',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AttendanceReportsScreen(),
            ),
          ),
          GoRoute(
            path: '/reports',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ReportsScreen(),
            ),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SettingsScreen(),
            ),
          ),
          GoRoute(
            path: '/settings/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
          GoRoute(
            path: '/settings/general',
            builder: (context, state) => const GeneralSettingsScreen(),
          ),
          GoRoute(
            path: '/settings/receipts',
            builder: (context, state) => const ReceiptSettingsScreen(),
          ),
          GoRoute(
            path: '/settings/security',
            builder: (context, state) => const SecuritySettingsScreen(),
          ),
          GoRoute(
            path: '/settings/security/pin-setup',
            builder: (context, state) => const PinSetupScreen(),
          ),
          GoRoute(
            path: '/settings/notifications',
            builder: (context, state) => const NotificationSettingsScreen(),
          ),
          GoRoute(
            path: '/settings/backup',
            builder: (context, state) => const BackupSettingsScreen(),
          ),
          GoRoute(
            path: '/settings/import-export',
            builder: (context, state) => const ImportExportScreen(),
          ),
          GoRoute(
            path: '/settings/privacy',
            builder: (context, state) => const PrivacyScreen(),
          ),
          GoRoute(
            path: '/settings/help',
            builder: (context, state) => const HelpScreen(),
          ),
          GoRoute(
            path: '/settings/payment-gateways',
            builder: (context, state) => const PaymentGatewaySettingsScreen(),
          ),
          GoRoute(
            path: '/cloud/auth',
            builder: (context, state) => const CloudAuthScreen(),
          ),
          GoRoute(
            path: '/cloud/sync',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SyncStatusScreen(),
            ),
          ),
          GoRoute(
            path: '/guardian',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: GuardianPortalScreen(accessToken: ''),
            ),
          ),
          GoRoute(
            path: '/guardian/login',
            builder: (context, state) => const GuardianLoginScreen(),
          ),
          GoRoute(
            path: '/settings/payment-gateways',
            builder: (context, state) => const PaymentGatewaySettingsScreen(),
          ),
          GoRoute(
            path: '/more',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: MoreScreen(),
            ),
          ),
        ],
      ),
    ],
  );
});

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  Timer? _lockTimer;

  static const _tabs = ['/', '/students', '/fees', '/attendance', '/more'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lockTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _startLockTimer();
    } else if (state == AppLifecycleState.resumed) {
      _lockTimer?.cancel();
    }
  }

  void _startLockTimer() async {
    final service = ref.read(securityServiceProvider);
    final timeout = await service.getLockTimeout();
    _lockTimer?.cancel();
    _lockTimer = Timer(Duration(minutes: timeout), () {
      ref.read(appLockedProvider.notifier).state = true;
    });
  }

  void _onTabTapped(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
    context.go(_tabs[index]);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final location = GoRouterState.of(context).matchedLocation;
    final idx = _tabs.indexOf(location);
    if (idx != -1 && idx != _currentIndex) {
      setState(() => _currentIndex = idx);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _onTabTapped,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Students',
          ),
          NavigationDestination(
            icon: Icon(Icons.payments_outlined),
            selectedIcon: Icon(Icons.payments),
            label: 'Fees',
          ),
          NavigationDestination(
            icon: Icon(Icons.check_circle_outline),
            selectedIcon: Icon(Icons.check_circle),
            label: 'Attendance',
          ),
          NavigationDestination(
            icon: Icon(Icons.more_horiz),
            selectedIcon: Icon(Icons.more_horiz),
            label: 'More',
          ),
        ],
      ),
    );
  }
}
