/// Debug-only demo data generator.
/// Toggle from the debug menu in More screen.
class DemoDataGenerator {
  static Future<void> seed() async {
    // In a full implementation this would insert 20 students, 3 batches,
    // and 6 months of invoices/payments into the Drift database.
    // For the skeleton, this is a placeholder.
    // TODO: Implement with AppDatabase dependency injection.
  }

  static Future<void> clear() async {
    // Clear all demo data.
  }
}
