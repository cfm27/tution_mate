import 'package:flutter/material.dart';

/// Design system colors for Tuition Mate.
class AppColors {
  // Light theme
  static const primary = Color(0xFF4F46E5);
  static const primaryDark = Color(0xFF3730A3);
  static const accent = Color(0xFF14B8A6);
  static const success = Color(0xFF16A34A);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFDC2626);
  static const background = Color(0xFFF8FAFC);
  static const surface = Color(0xFFFFFFFF);
  static const text = Color(0xFF0F172A);
  static const mutedText = Color(0xFF64748B);
  static const border = Color(0xFFE2E8F0);

  // Dark theme
  static const darkBackground = Color(0xFF0B1120);
  static const darkSurface = Color(0xFF111827);
  static const darkText = Color(0xFFF1F5F9);
  static const darkMutedText = Color(0xFF94A3B8);
  static const darkBorder = Color(0xFF1E293B);
}

/// Typography scale.
class AppTypography {
  static const display = 28.0;
  static const title = 20.0;
  static const body = 16.0;
  static const caption = 13.0;
}

/// Spacing grid (8-pt).
class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}

/// Shape radii.
class AppRadii {
  static const card = 16.0;
  static const button = 12.0;
  static const input = 12.0;
}
