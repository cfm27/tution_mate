import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/settings_entities.dart';
import 'settings_providers.dart';

/// General settings screen - language, currency, theme, billing defaults.
class GeneralSettingsScreen extends ConsumerStatefulWidget {
  const GeneralSettingsScreen({super.key});

  @override
  ConsumerState<GeneralSettingsScreen> createState() => _GeneralSettingsScreenState();
}

class _GeneralSettingsScreenState extends ConsumerState<GeneralSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  
  String _currency = 'BDT';
  String _language = 'en';
  String _themeMode = 'system';
  int _billingDay = 1;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settings = await ref.read(settingsRepositoryProvider).getAppSettings();
    if (mounted) {
      setState(() {
        _currency = settings.currency;
        _language = settings.language;
        _themeMode = settings.themeMode;
        _billingDay = settings.defaultBillingDay;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final settings = AppSettings(
      currency: _currency,
      language: _language,
      themeMode: _themeMode,
      defaultBillingDay: _billingDay,
    );

    await ref.read(settingsRepositoryProvider).updateAppSettings(settings);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Settings saved'), backgroundColor: AppColors.success),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('General Settings')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Currency
            _SectionHeader(title: 'Currency & Language'),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _currency,
              decoration: const InputDecoration(labelText: 'Currency', border: OutlineInputBorder()),
              items: availableCurrencies.map((c) {
                return DropdownMenuItem(
                  value: c.code,
                  child: Text('${c.symbol} ${c.name} (${c.code})'),
                );
              }).toList(),
              onChanged: (v) => setState(() => _currency = v!),
            ),
            const SizedBox(height: 16),

            // Language
            DropdownButtonFormField<String>(
              value: _language,
              decoration: const InputDecoration(labelText: 'Language', border: OutlineInputBorder()),
              items: availableLanguages.map((l) {
                return DropdownMenuItem(value: l.code, child: Text(l.name));
              }).toList(),
              onChanged: (v) => setState(() => _language = v!),
            ),
            const SizedBox(height: 24),

            // Theme
            _SectionHeader(title: 'Appearance'),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _themeMode,
              decoration: const InputDecoration(labelText: 'Theme', border: OutlineInputBorder()),
              items: availableThemeModes.map((t) {
                return DropdownMenuItem(value: t.value, child: Text(t.label));
              }).toList(),
              onChanged: (v) => setState(() => _themeMode = v!),
            ),
            const SizedBox(height: 24),

            // Billing defaults
            _SectionHeader(title: 'Billing Defaults'),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: _billingDay,
              decoration: const InputDecoration(labelText: 'Default Billing Day', border: OutlineInputBorder()),
              items: availableBillingDays.map((d) {
                return DropdownMenuItem(value: d, child: Text('Day $d of each month'));
              }).toList(),
              onChanged: (v) => setState(() => _billingDay = v!),
            ),
            const SizedBox(height: 24),

            // Save button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _save,
                child: const Text('Save Settings'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 4, height: 20, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      ],
    );
  }
}
