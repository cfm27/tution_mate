import 'package:flutter/material.dart';

import 'attendance_tracking_screen.dart';

/// Redirect attendance tab to tracking screen.
class AttendanceScreen extends StatelessWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AttendanceTrackingScreen();
  }
}
