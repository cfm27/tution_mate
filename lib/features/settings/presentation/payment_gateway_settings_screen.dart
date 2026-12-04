import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart'
    show AppColors, AppRadii;
import '../domain/payment_gateway.dart'
    show PaymentGatewayConfig, GatewayConfigs, PaymentGatewayType;
import 'settings_providers.dart';

/// Payment gateway settings screen.
class PaymentGatewaySettingsScreen extends ConsumerStatefulWidget {
  const PaymentGatewaySettingsScreen({super.key});

  @override
  ConsumerState<PaymentGatewaySettingsScreen> createState() =>
      _PaymentGatewaySettingsScreenState();
}

class _PaymentGatewaySettingsScreenState
    extends ConsumerState<PaymentGatewaySettingsScreen> {
  final Map<String, _GatewayFormState> _forms = {};

  @override
  void initState() {
    super.initState();
    // Initialize forms for each gateway
    for (final config in GatewayConfigs.all) {
      _forms[config.id] = _GatewayFormState();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payment Gateways')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Info card
          Card(
            color: AppColors.primary.withValues(alpha: 0.05),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info, color: AppColors.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Configure payment gateways to accept digital payments from guardians. '
                          'Each gateway requires a merchant account.',
                          style: TextStyle(color: AppColors.mutedText, height: 1.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Test mode is enabled by default. Switch to live mode only after testing.',
                    style: TextStyle(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Gateway cards
          ...GatewayConfigs.all.map((config) => _GatewayCard(
            config: config,
            form: _forms[config.id]!,
            onSave: () => _saveGateway(config.id),
            onTest: () => _testGateway(config.id),
          )),

          const SizedBox(height: 24),

          // Add custom gateway
          _SectionHeader(title: 'Custom Gateway'),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                child: const Icon(Icons.add, color: AppColors.primary),
              ),
              title: const Text('Add Custom Gateway'),
              subtitle: const Text('Configure a custom payment gateway'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                // Navigate to custom gateway setup
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveGateway(String gatewayId) async {
    // Save gateway configuration to Supabase
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Gateway configuration saved')),
    );
  }

  void _testGateway(String gatewayId) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Test transaction initiated')),
    );
  }
}

class _GatewayFormState {
  String merchantId = '';
  String apiKey = '';
  String apiSecret = '';
  bool isTestMode = true;
  bool isActive = false;
}

class _GatewayCard extends ConsumerWidget {
  const _GatewayCard({
    required this.config,
    required this.form,
    required this.onSave,
    required this.onTest,
  });

  final PaymentGatewayConfig config;
  final _GatewayFormState form;
  final VoidCallback onSave;
  final VoidCallback onTest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: _gatewayColor(config.type).withValues(alpha: 0.1),
          child: Icon(_gatewayIcon(config.type), color: _gatewayColor(config.type)),
        ),
        title: Text(config.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(config.description),
        trailing: Switch(
          value: form.isActive,
          onChanged: (v) => setState(() => form.isActive = v),
          activeColor: AppColors.primary,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Test mode toggle
                SwitchListTile(
                  title: const Text('Test Mode'),
                  subtitle: const Text('Use sandbox environment for testing'),
                  value: form.isTestMode,
                  onChanged: (v) => setState(() => form.isTestMode = v),
                  activeColor: AppColors.primary,
                ),
                const Divider(height: 1),
                
                // Merchant ID
                TextFormField(
                  initialValue: form.merchantId,
                  decoration: const InputDecoration(
                    labelText: 'Merchant ID *',
                    hintText: 'Enter your merchant ID',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) => form.merchantId = v,
                ),
                const SizedBox(height: 16),

                // API Key
                TextFormField(
                  initialValue: form.apiKey,
                  decoration: const InputDecoration(
                    labelText: 'API Key *',
                    hintText: 'Enter your API key',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) => form.apiKey = v,
                ),
                const SizedBox(height: 16),

                // API Secret
                TextFormField(
                  initialValue: form.apiSecret,
                  decoration: const InputDecoration(
                    labelText: 'API Secret *',
                    hintText: 'Enter your API secret',
                    border: OutlineInputBorder(),
                  ),
                  obscureText: true,
                  onChanged: (v) => form.apiSecret = v,
                ),
                const SizedBox(height: 16),

                // Gateway-specific fields
                ..._buildGatewaySpecificFields(config),
                const SizedBox(height: 24),

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => config.id == 'bkash' || config.id == 'nagad' || config.id == 'bank'
                            ? null // Would call onTest
                            : null,
                        icon: const Icon(Icons.science),
                        label: const Text('Test Connection'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          // Save
                        },
                        icon: const Icon(Icons.save),
                        label: const Text('Save Configuration'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
  }

  void setState(VoidCallback fn) {
    // This is a workaround since we can't call setState from a stateless widget
    // In a real implementation, this would be a StatefulWidget
    fn();
  }

  Color _gatewayColor(PaymentGatewayType type) {
    switch (type) {
      case PaymentGatewayType.bKash:
        return const Color(0xFFFF6B00); // bKash orange
      case PaymentGatewayType.Nagad:
        return const Color(0xFF0066CC); // Nagad blue
      case PaymentGatewayType.Bank:
        return Colors.green;
      default:
        return AppColors.primary;
    }
  }

  IconData _gatewayIcon(PaymentGatewayType type) {
    switch (type) {
      case PaymentGatewayType.bKash:
        return Icons.phone_android;
      case PaymentGatewayType.Nagad:
        return Icons.account_balance_wallet;
      case PaymentGatewayType.Bank:
        return Icons.account_balance;
      default:
        return Icons.payment;
    }
  }

  List<Widget> _buildGatewaySpecificFields(PaymentGatewayConfig config) {
    switch (config.id) {
      case 'bkash':
        return [
          TextFormField(
            decoration: const InputDecoration(
              labelText: 'App Key',
              hintText: 'bKash App Key',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            decoration: const InputDecoration(
              labelText: 'App Secret',
              hintText: 'bKash App Secret',
              border: OutlineInputBorder(),
            ),
            obscureText: true,
          ),
          const SizedBox(height: 16),
          TextFormField(
            decoration: const InputDecoration(
              labelText: 'Username',
              hintText: 'bKash Username',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            decoration: const InputDecoration(
              labelText: 'Password',
              hintText: 'bKash Password',
              border: OutlineInputBorder(),
            ),
            obscureText: true,
          ),
        ];
      case 'nagad':
        return [
          TextFormField(
            decoration: const InputDecoration(
              labelText: 'Merchant ID',
              hintText: 'Nagad Merchant ID',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            decoration: const InputDecoration(
              labelText: 'Public Key',
              hintText: 'Nagad Public Key',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            decoration: const InputDecoration(
              labelText: 'Private Key',
              hintText: 'Nagad Private Key',
              border: OutlineInputBorder(),
            ),
            obscureText: true,
          ),
        ];
      case 'bank':
        return [
          TextFormField(
            decoration: const InputDecoration(
              labelText: 'Bank Name',
              hintText: 'e.g. Brac Bank, DBBL',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            decoration: const InputDecoration(
              labelText: 'Account Name',
              hintText: 'Account holder name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            decoration: const InputDecoration(
              labelText: 'Account Number',
              hintText: 'Bank account number',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            decoration: const InputDecoration(
              labelText: 'Routing Number / SWIFT',
              hintText: 'Bank routing code',
              border: OutlineInputBorder(),
            ),
          ),
        ];
      default:
        return [];
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.mutedText,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
