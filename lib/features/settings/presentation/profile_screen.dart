import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../data/settings_repository.dart';
import '../domain/settings_entities.dart';
import 'settings_providers.dart';

/// Profile screen - edit name, phone, institute, logo.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _instituteCtrl = TextEditingController();
  File? _logoFile;
  String? _existingLogoPath;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await ref.read(settingsRepositoryProvider).getTeacherProfile();
    if (profile != null && mounted) {
      _nameCtrl.text = profile.name;
      _phoneCtrl.text = profile.phone ?? '';
      _instituteCtrl.text = profile.instituteName ?? '';
      _existingLogoPath = profile.logoPath;
      setState(() {});
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _instituteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024);
    if (picked != null && mounted) {
      setState(() => _logoFile = File(picked.path));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(settingsRepositoryProvider);
      
      // Update profile fields
      await repo.updateProfileField('name', _nameCtrl.text.trim());
      await repo.updateProfileField('phone', _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim());
      await repo.updateProfileField('instituteName', _instituteCtrl.text.trim().isEmpty ? null : _instituteCtrl.text.trim());
      
      // TODO: Save logo file and update logoPath
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile saved'), backgroundColor: AppColors.success),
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
      appBar: AppBar(title: const Text('Profile')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Logo/Photo picker
                  Center(
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 60,
                          backgroundImage: _logoFile != null
                              ? FileImage(_logoFile!)
                              : (_existingLogoPath != null && File(_existingLogoPath!).existsSync()
                                  ? FileImage(File(_existingLogoPath!))
                                  : null) as ImageProvider?,
                          backgroundColor: AppColors.border,
                          child: (_logoFile == null && (_existingLogoPath == null || !File(_existingLogoPath!).existsSync()))
                              ? const Icon(Icons.person, size: 60, color: AppColors.mutedText)
                              : null,
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: CircleAvatar(
                            radius: 22,
                            backgroundColor: AppColors.primary,
                            child: IconButton(
                              icon: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                              onPressed: _pickLogo,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Name
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Teacher Name *',
                      hintText: 'e.g. Ayesha Rahman',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Name is required';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Institute name
                  TextFormField(
                    controller: _instituteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Institute / Tuition Name',
                      hintText: 'e.g. Bright Minds Coaching',
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Phone
                  TextFormField(
                    controller: _phoneCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      hintText: 'e.g. 01712345678',
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 24),

                  // Save button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _save,
                      child: const Text('Save Profile'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
