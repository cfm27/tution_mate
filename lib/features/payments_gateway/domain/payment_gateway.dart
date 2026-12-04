import 'package:equatable/equatable.dart';

/// Payment gateway types.
enum PaymentGatewayType { bKash, Nagad, Bank, Other }

/// Payment status from gateway.
enum GatewayPaymentStatus { pending, completed, failed, refunded, cancelled }

/// Abstract payment gateway interface.
abstract class PaymentGateway {
  String get id;
  PaymentGatewayType get type;
  String get name;
  bool get isTestMode;

  /// Initialize the gateway with credentials.
  Future<void> initialize({
    required String merchantId,
    required String apiKey,
    required String apiSecret,
    Map<String, dynamic> config = const {},
  });

  /// Create a payment request.
  Future<PaymentRequestResult> createPayment({
    required String paymentId,
    required double amount,
    required String currency,
    required String callbackUrl,
    String? reference,
    Map<String, dynamic> metadata = const {},
  });

  /// Check payment status.
  Future<PaymentStatusResult> checkStatus(String externalTransactionId);

  /// Handle callback/notification from gateway.
  Future<PaymentCallbackResult> handleCallback(Map<String, dynamic> callbackData);

  /// Refund a payment.
  Future<RefundResult> refund({
    required String externalTransactionId,
    required double amount,
    String? reason,
  });

  /// Get gateway configuration for display.
  GatewayConfig getConfig();
}

/// Result of creating a payment request.
class PaymentRequestResult extends Equatable {
  final bool success;
  final String? externalTransactionId;
  final String? paymentUrl; // For redirect-based gateways
  final String? qrCodeData; // For QR code based gateways
  final String? errorMessage;
  final Map<String, dynamic> rawResponse;

  const PaymentRequestResult({
    required this.success,
    this.externalTransactionId,
    this.paymentUrl,
    this.qrCodeData,
    this.errorMessage,
    this.rawResponse = const {},
  });

  @override
  List<Object?> get props => [success, externalTransactionId, paymentUrl, qrCodeData, errorMessage, rawResponse];
}

/// Result of checking payment status.
class PaymentStatusResult extends Equatable {
  final bool success;
  final GatewayPaymentStatus status;
  final String externalTransactionId;
  final double amountPaid;
  final String? errorMessage;
  final Map<String, dynamic> rawResponse;

  const PaymentStatusResult({
    required this.success,
    required this.status,
    required this.externalTransactionId,
    this.amountPaid = 0,
    this.errorMessage,
    this.rawResponse = const {},
  });

  @override
  List<Object?> get props => [success, status, externalTransactionId, amountPaid, errorMessage, rawResponse];
}

/// Result of handling a callback.
class PaymentCallbackResult extends Equatable {
  final bool success;
  final String? paymentId;
  final String? externalTransactionId;
  final GatewayPaymentStatus status;
  final double amount;
  final String? errorMessage;

  const PaymentCallbackResult({
    required this.success,
    this.paymentId,
    this.externalTransactionId,
    required this.status,
    this.amount = 0,
    this.errorMessage,
  });

  @override
  List<Object?> get props => [success, paymentId, externalTransactionId, status, amount, errorMessage];
}

/// Result of a refund.
class RefundResult extends Equatable {
  final bool success;
  final String? refundId;
  final double amountRefunded;
  final String? errorMessage;

  const RefundResult({
    required this.success,
    this.refundId,
    this.amountRefunded = 0,
    this.errorMessage,
  });

  @override
  List<Object?> get props => [success, refundId, amountRefunded, errorMessage];
}

/// Gateway configuration for display.
class GatewayConfig extends Equatable {
  final String id;
  final String name;
  final String description;
  final String icon; // Icon name or asset path
  final List<String> supportedCurrencies;
  final double minAmount;
  final double maxAmount;
  final bool supportsRefund;
  final bool supportsPartialRefund;
  final bool requiresRedirect;
  final bool supportsQRCode;

  const GatewayConfig({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    this.supportedCurrencies = const ['BDT'],
    this.minAmount = 1,
    this.maxAmount = 100000,
    this.supportsRefund = true,
    this.supportsPartialRefund = true,
    this.requiresRedirect = false,
    this.supportsQRCode = false,
  });

  @override
  List<Object?> get props => [id, name, description, icon, supportedCurrencies, minAmount, maxAmount, supportsRefund, supportsPartialRefund, requiresRedirect, supportsQRCode];
}

/// Predefined gateway configurations.
class GatewayConfigs {
  static const GatewayConfig bKash = GatewayConfig(
    id: 'bkash',
    name: 'bKash',
    description: 'Bangladesh\'s largest mobile financial service',
    icon: 'bkash',
    supportedCurrencies: ['BDT'],
    minAmount: 10,
    maxAmount: 50000,
    supportsRefund: true,
    supportsPartialRefund: true,
    requiresRedirect: true,
    supportsQRCode: true,
  );

  static const GatewayConfig nagad = GatewayConfig(
    id: 'nagad',
    name: 'Nagad',
    description: 'Bangladesh Post Office\'s digital financial service',
    icon: 'nagad',
    supportedCurrencies: ['BDT'],
    minAmount: 10,
    maxAmount: 50000,
    supportsRefund: true,
    supportsPartialRefund: true,
    requiresRedirect: true,
    supportsQRCode: true,
  );

  static const GatewayConfig bank = GatewayConfig(
    id: 'bank',
    name: 'Bank Transfer',
    description: 'Direct bank transfer',
    icon: 'bank',
    supportedCurrencies: ['BDT', 'USD', 'EUR'],
    minAmount: 100,
    maxAmount: 1000000,
    supportsRefund: true,
    supportsPartialRefund: true,
    requiresRedirect: false,
    supportsQRCode: false,
  );

  static List<GatewayConfig> get all => [bKash, nagad, bank];

  static GatewayConfig? getById(String id) {
    switch (id) {
      case 'bkash':
        return bKash;
      case 'nagad':
        return nagad;
      case 'bank':
        return bank;
      default:
        return null;
    }
  }
}

/// Abstract bKash gateway implementation.
abstract class BKashGateway implements PaymentGateway {
  @override
  String get id => 'bkash';

  @override
  PaymentGatewayType get type => PaymentGatewayType.bKash;

  @override
  String get name => 'bKash';

  @override
  GatewayConfig getConfig() => GatewayConfigs.bKash;
}

/// Abstract Nagad gateway implementation.
abstract class NagadGateway implements PaymentGateway {
  @override
  String get id => 'nagad';

  @override
  PaymentGatewayType get type => PaymentGatewayType.Nagad;

  @override
  String get name => 'Nagad';

  @override
  GatewayConfig getConfig() => GatewayConfigs.nagad;
}

/// Abstract Bank gateway implementation.
abstract class BankGateway implements PaymentGateway {
  @override
  String get id => 'bank';

  @override
  PaymentGatewayType get type => PaymentGatewayType.Bank;

  @override
  String get name => 'Bank Transfer';

  @override
  GatewayConfig getConfig() => GatewayConfigs.bank;
}

/// Factory for creating payment gateways.
class PaymentGatewayFactory {
  static PaymentGateway? create(String gatewayId) {
    switch (gatewayId) {
      case 'bkash':
        return _createBKashGateway();
      case 'nagad':
        return _createNagadGateway();
      case 'bank':
        return _createBankGateway();
      default:
        return null;
    }
  }

  static PaymentGateway? _createBKashGateway() {
    // In a real implementation, this would return a concrete bKash implementation
    // that uses the bKash API SDK or REST API
    return null;
  }

  static PaymentGateway? _createNagadGateway() {
    return null;
  }

  static PaymentGateway? _createBankGateway() {
    return null;
  }
}

/// Payment service that manages gateways and processes payments.
class PaymentService {
  final Map<String, PaymentGateway> _gateways = {};

  /// Register a gateway.
  void registerGateway(PaymentGateway gateway) {
    _gateways[gateway.id] = gateway;
  }

  /// Get a gateway by ID.
  PaymentGateway? getGateway(String id) => _gateways[id];

  /// Get all registered gateways.
  List<PaymentGateway> getAllGateways() => _gateways.values.toList();

  /// Get enabled gateways.
  List<PaymentGateway> getEnabledGateways() =>
      _gateways.values.where((g) => g.getConfig().maxAmount > 0).toList();

  /// Initialize all gateways with their configurations.
  Future<void> initializeGateways(Map<String, Map<String, dynamic>> configs) async {
    for (final entry in configs.entries) {
      final gateway = PaymentGatewayFactory.create(entry.key);
      if (gateway != null) {
        await gateway.initialize(
          merchantId: entry.value['merchantId'] ?? '',
          apiKey: entry.value['apiKey'] ?? '',
          apiSecret: entry.value['apiSecret'] ?? '',
          config: entry.value['config'] ?? {},
        );
        _gateways[entry.key] = gateway;
      }
    }
  }

  /// Process a payment through the appropriate gateway.
  Future<PaymentRequestResult> processPayment({
    required String gatewayId,
    required String paymentId,
    required double amount,
    required String currency,
    required String callbackUrl,
    String? reference,
    Map<String, dynamic> metadata = const {},
  }) async {
    final gateway = _gateways[gatewayId];
    if (gateway == null) {
      return PaymentRequestResult(
        success: false,
        errorMessage: 'Gateway not found: $gatewayId',
      );
    }

    return await gateway.createPayment(
      paymentId: paymentId,
      amount: amount,
      currency: currency,
      callbackUrl: callbackUrl,
      reference: reference,
    );
  }

  /// Check payment status.
  Future<PaymentStatusResult> checkPaymentStatus(String gatewayId, String externalTransactionId) async {
    final gateway = _gateways[gatewayId];
    if (gateway == null) {
      return PaymentStatusResult(
        success: false,
        status: GatewayPaymentStatus.failed,
        externalTransactionId: externalTransactionId,
        errorMessage: 'Gateway not found: $gatewayId',
      );
    }

    return await gateway.checkStatus(externalTransactionId);
  }

  /// Handle gateway callback.
  Future<PaymentCallbackResult> handleCallback(String gatewayId, Map<String, dynamic> callbackData) async {
    final gateway = _gateways[gatewayId];
    if (gateway == null) {
      return PaymentCallbackResult(
        success: false,
        status: GatewayPaymentStatus.failed,
        errorMessage: 'Gateway not found: $gatewayId',
      );
    }

    return await gateway.handleCallback(callbackData);
  }

  /// Get all gateway configurations for display.
  List<GatewayConfig> getAllGatewayConfigs() {
    return _gateways.values.map((g) => g.getConfig()).toList();
  }

  /// Get a gateway config by ID.
  GatewayConfig? getGatewayConfig(String id) {
    final gateway = _gateways[id];
    return gateway?.getConfig();
  }
}

/// Provider for payment service.
final paymentServiceProvider = Provider<PaymentService>((ref) {
  return PaymentService();
});
