import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart'
    show AppColors, AppRadii;
import '../data/settings_repository.dart';
import '../domain/settings_entities.dart'
    show LateFeeConfig, ReceiptCustomization;
import 'settings_providers.dart';

/// Receipt settings screen - logo, footer, signature, late fee rules.
class ReceiptSettingsScreen extends ConsumerStatefulWidget {
  const ReceiptSettingsScreen({super.key});

  @override
  ConsumerState<ReceiptSettingsScreen> createState() => _ReceiptSettingsScreenState();
}

class _ReceiptSettingsScreenState extends ConsumerState<ReceiptSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  
  File? _logoFile;
  String? _existingLogoPath;
  final _footerCtrl = TextEditingController();
  File? _signatureFile;
  String? _existingSignaturePath;
  
  // Late fee
  bool _lateFeeEnabled = true;
  int _graceDays = 0;
  String _lateFeeType = 'flat';
  final _flatAmountCtrl = TextEditingController();
  final _perDayAmountCtrl = TextEditingController();

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final repo = ref.read(settingsRepositoryProvider);
    
    final customization = await repo.getReceiptCustomization();
    final lateFee = await repo.getLateFeeConfig();
    
    if (mounted) {
      setState(() {
        _existingLogoPath = customization.logoPath;
        _footerCtrl.text = customization.footerNote ?? '';
        _existingSignaturePath = customization.signaturePath;
        _lateFeeEnabled = lateFee.enabled;
        _graceDays = lateFee.graceDays;
        _lateFeeType = lateFee.lateFeeType;
        _flatAmountCtrl.text = lateFee.flatAmount.toStringAsFixed(0);
        _perDayAmountCtrl.text = lateFee.perDayAmount.toStringAsFixed(0);
      });
    }
  }

  @override
  void dispose() {
    _footerCtrl.dispose();
    _flatAmountCtrl.dispose();
    _perDayAmountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024);
    if (picked != null && mounted) {
      setState(() => _logoFile = File(picked.path));
    }
  }

  Future<void> _pickSignature() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024);
    if (picked != null && mounted) {
      setState(() => _signatureFile = File(picked.path));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(settingsRepositoryProvider);
      
      // Save receipt customization
      await repo.updateReceiptCustomization(ReceiptCustomization(
        logoPath: _logoFile?.path, // Would save file and store path
        footerNote: _footerCtrl.text.trim().isEmpty ? null : _footerCtrl.text.trim(),
        signaturePath: _signatureFile?.path,
      ));

      // Save late fee config
      await repo.updateLateFeeConfig(LateFeeConfig(
        enabled: _lateFeeEnabled,
        graceDays: _graceDays,
        lateFeeType: _lateFeeType,
        flatAmount: double.tryParse(_flatAmountCtrl.text) ?? 0,
        perDayAmount: double.tryParse(_perDayAmountCtrl.text) ?? 0,
      ));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Receipt settings saved'), backgroundColor: AppColors.success),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Receipt Settings')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Logo section
                  _SectionHeader(title: 'Receipt Logo'),
                  const SizedBox(height: 12),
                  Center(
                    child: Stack(
                      children: [
                        Container(
                          width: 120,
                          height: 60,
                          decoration: BoxDecoration(
                            color: AppColors.border,
                            borderRadius: BorderRadius.circular(8),
                            image: _logoFile != null
                                ? DecorationImage(image: FileImage(_logoFile!), fit: BoxFit.contain)
                                : (_existingLogoPath != null && File(_existingLogoPath!).existsSync()
                                    ? DecorationImage(image: FileImage(File(_existingLogoPath!)), fit: BoxFit.contain)
                                    : null),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: CircleAvatar(
                            radius: 20,
                            backgroundColor: AppColors.primary,
                            child: IconButton(
                              icon: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
                              onPressed: _pickLogo,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Footer note
                  _SectionHeader(title: 'Footer Note'),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _footerCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Footer Note',
                      hintText: 'e.g. Thank you for your payment!',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 24),

                  // Signature
                  _SectionHeader(title: 'Signature'),
                  const SizedBox(height: 12),
                  Center(
                    child: Stack(
                      children: [
                        Container(
                          width: 200,
                          height: 80,
                          decoration: BoxDecoration(
                            color: AppColors.border,
                            borderRadius: BorderRadius.circular(8),
                            image: _signatureFile != null
                                ? DecorationImage(image: FileImage(_signatureFile!), fit: BoxFit.contain)
                                : (_existingSignaturePath != null && File(_existingSignaturePath!).existsSync()
                                    ? DecorationImage(image: FileImage(File(_existingSignaturePath!)), fit: BoxFit.contain)
                                    : null),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: CircleAvatar(
                            radius: 20,
                            backgroundColor: AppColors.primary,
                            child: IconButton(
                              icon: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
                              onPressed: _pickSignature,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Late fee settings
                  _SectionHeader(title: 'Late Fee Rules'),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text('Enable Late Fees'),
                    value: _lateFeeEnabled,
                    onChanged: (v) => setState(() => _lateFeeEnabled = v),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    initialValue: _graceDays.toString(),
                    decoration: const InputDecoration(labelText: 'Grace Days', border: OutlineInputBorder()),
                    keyboardType: TextInputType.number,
                    onChanged: (v) => _graceDays = int.tryParse(v) ?? 0,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _lateFeeType,
                    decoration: const InputDecoration(labelText: 'Late Fee Type', border: OutlineInputBorder()),
                    items: availableLateFeeTypes.map((t) {
                      return DropdownMenuItem(value: t.value, child: Text(t.label));
                    }).toList(),
                    onChanged: (v) => setState(() => _lateFeeType = v!),
                  ),
                  const SizedBox(height: 16),
                  if (_lateFeeType == 'flat') ...[
                    TextFormField(
                      controller: _flatAmountCtrl,
                      decoration: const InputDecoration(labelText: 'Flat Amount (৳)', border: OutlineInputBorder(), prefixText: '৳ '),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (_lateFeeType == 'perDay') ...[
                    TextFormField(
                      controller: _perDayAmountCtrl,
                      decoration: const InputDecoration(labelText: 'Per Day Amount (৳)', border: OutlineInputBorder(), prefixText: '৳ '),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Save button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _save,
                      child: const Text('Save Receipt Settings'),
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
