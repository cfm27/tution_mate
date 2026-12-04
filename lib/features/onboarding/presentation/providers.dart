import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../data/onboarding_repository.dart';
import '../domain/onboarding_state.dart';

/// Provider for the app database.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Provider for onboarding repository.
final onboardingRepositoryProvider = Provider<OnboardingRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return OnboardingRepository(db);
});

/// Provider for onboarding completion status.
final onboardingCompleteProvider = FutureProvider<bool>((ref) async {
  final repo = ref.watch(onboardingRepositoryProvider);
  return repo.isOnboardingComplete();
});

/// Provider for the onboarding draft (teacher profile being built).
final onboardingDraftProvider =
    StateNotifierProvider<OnboardingDraftNotifier, TeacherProfileDraft>(
  (ref) => OnboardingDraftNotifier(),
);

class OnboardingDraftNotifier extends StateNotifier<TeacherProfileDraft> {
  OnboardingDraftNotifier() : super(const TeacherProfileDraft());

  void updateName(String name) {
    state = state.copyWith(name: name);
  }

  void updateInstituteName(String? name) {
    state = state.copyWith(instituteName: name);
  }

  void updatePhone(String? phone) {
    state = state.copyWith(phone: phone);
  }

  void updateLogoPath(String? path) {
    state = state.copyWith(logoPath: path);
  }

  void updateCurrency(String currency) {
    state = state.copyWith(currency: currency);
  }

  void updateLanguage(String language) {
    state = state.copyWith(language: language);
  }

  void updateBillingDay(int day) {
    state = state.copyWith(defaultBillingDay: day);
  }
}
