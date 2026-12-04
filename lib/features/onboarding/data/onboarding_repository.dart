import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../domain/onboarding_state.dart';

/// Repository for onboarding-related data operations.
class OnboardingRepository {
  OnboardingRepository(this._db);

  final AppDatabase _db;
  static const _uuid = Uuid();

  /// Check if onboarding is complete (teacher profile exists).
  Future<bool> isOnboardingComplete() async {
    final profile = await (_db.select(_db.teacherProfiles)
          ..where((t) => t.isDeleted.equals(false)))
        .getSingleOrNull();
    return profile != null;
  }

  /// Save teacher profile from onboarding draft.
  Future<void> saveTeacherProfile(TeacherProfileDraft draft) async {
    final now = DateTime.now();
    await _db.into(_db.teacherProfiles).insert(
          TeacherProfilesCompanion.insert(
            id: _uuid.v4(),
            name: draft.name,
            phone: Value(draft.phone),
            instituteName: Value(draft.instituteName),
            logoPath: Value(draft.logoPath),
            currency: Value(draft.currency),
            language: Value(draft.language),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  /// Get the current teacher profile.
  Future<TeacherProfile?> getTeacherProfile() async {
    return (_db.select(_db.teacherProfiles)
          ..where((t) => t.isDeleted.equals(false)))
        .getSingleOrNull();
  }
}
