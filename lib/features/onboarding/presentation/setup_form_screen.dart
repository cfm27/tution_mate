import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../security/presentation/pin_setup_screen.dart';
import 'providers.dart';

class SetupFormScreen extends ConsumerStatefulWidget {
  const SetupFormScreen({super.key});

  @override
  ConsumerState<SetupFormScreen> createState() => _SetupFormScreenState();
}

class _SetupFormScreenState extends ConsumerState<SetupFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _instituteCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  String _currency = 'BDT';
  String _language = 'en';
  int _billingDay = 1;
  String? _logoPath;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _instituteCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _continue() {
    if (!_formKey.currentState!.validate()) return;

    final notifier = ref.read(onboardingDraftProvider.notifier);
    notifier.updateName(_nameCtrl.text.trim());
    notifier.updateInstituteName(
      _instituteCtrl.text.trim().isEmpty ? null : _instituteCtrl.text.trim(),
    );
    notifier.updatePhone(
      _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
    );
    notifier.updateCurrency(_currency);
    notifier.updateLanguage(_language);
    notifier.updateBillingDay(_billingDay);
    notifier.updateLogoPath(_logoPath);

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PinSetupScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Setup your profile'),
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  // Teacher name (required)
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Teacher name *',
                      hintText: 'e.g. Ayesha Rahman',
                    ),
                    textCapitalization: TextCapitalization.words,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Please enter your name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Institute name (optional)
                  TextFormField(
                    controller: _instituteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Institute / Tuition name',
                      hintText: 'e.g. Bright Minds Coaching',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Phone
                  TextFormField(
                    controller: _phoneCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Phone number',
                      hintText: 'e.g. 01712345678',
                    ),
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9+\- ]')),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Logo/photo placeholder
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          // TODO: image_picker integration
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Photo picker coming soon'),
                            ),
                          );
                        },
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: AppColors.border,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            color: AppColors.mutedText,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Text(
                          'Add a logo or photo (optional)',
                          style: TextStyle(color: AppColors.mutedText),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Currency
                  DropdownButtonFormField<String>(
                    initialValue: _currency,
                    decoration: const InputDecoration(
                      labelText: 'Currency',
                    ),
                    items: const [
                      DropdownMenuItem(value: 'BDT', child: Text('BDT (৳)')),
                      DropdownMenuItem(value: 'USD', child: Text('USD ($)')),
                      DropdownMenuItem(value: 'INR', child: Text('INR (₹)')),
                      DropdownMenuItem(value: 'PKR', child: Text('PKR (₨)')),
                    ],
                    onChanged: (v) => setState(() => _currency = v!),
                  ),
                  const SizedBox(height: 16),

                  // Language
                  DropdownButtonFormField<String>(
                    initialValue: _language,
                    decoration: const InputDecoration(
                      labelText: 'Language',
                    ),
                    items: const [
                      DropdownMenuItem(value: 'en', child: Text('English')),
                      DropdownMenuItem(value: 'bn', child: Text('বাংলা')),
                    ],
                    onChanged: (v) => setState(() => _language = v!),
                  ),
                  const SizedBox(height: 16),

                  // Default billing day
                  DropdownButtonFormField<int>(
                    initialValue: _billingDay,
                    decoration: const InputDecoration(
                      labelText: 'Default billing day',
                    ),
                    items: List.generate(28, (i) {
                      final day = i + 1;
                      return DropdownMenuItem(
                        value: day,
                        child: Text('Day $day of each month'),
                      );
                    }),
                    onChanged: (v) => setState(() => _billingDay = v!),
                  ),
                ],
              ),
            ),

            // Sticky Continue button
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _continue,
                  child: const Text('Continue'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
