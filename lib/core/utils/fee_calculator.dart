/// Pure fee calculation logic — no DB dependency.
class FeeCalculator {
  /// Balance = invoice amount - discount + late fee - sum of payments.
  static double balance({
    required double invoiceAmount,
    required double discount,
    required double lateFee,
    required double totalPaid,
  }) {
    return invoiceAmount - discount + lateFee - totalPaid;
  }

  /// Apply a discount to an amount.
  static double applyDiscount({
    required double amount,
    required String discountType, // none | percent | flat
    required double discountValue,
  }) {
    switch (discountType) {
      case 'percent':
        return amount * (discountValue / 100);
      case 'flat':
        return discountValue.clamp(0, amount);
      default:
        return 0;
    }
  }

  /// Determine invoice status based on balance.
  static String statusForBalance(double balance, double totalPaid) {
    if (totalPaid <= 0) return 'unpaid';
    if (balance <= 0) return 'paid';
    return 'partial';
  }
}
