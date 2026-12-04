import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../data/student_repository.dart';
import '../domain/student_entity.dart';
import 'student_providers.dart';

/// Add/Edit student form — sectioned layout.
class StudentFormScreen extends ConsumerStatefulWidget {
  const StudentFormScreen({super.key, this.studentId});

  final String? studentId;

  @override
  ConsumerState<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends ConsumerState<StudentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _guardianNameCtrl = TextEditingController();
  final _guardianPhoneCtrl = TextEditingController();
  final _studentPhoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _schoolCtrl = TextEditingController();
  final _classLevelCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  File? _photoFile;
  String? _existingPhotoPath;
  String _status = 'active';
  double? _monthlyFeeOverride;
  int _billingDay = 1;
  String _discountType = 'none';
  double _discountValue = 0;
  final Set<String> _selectedBatchIds = {};

  DateTime? _joinedOn;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.studentId != null) {
      _loadStudent();
    }
  }

  Future<void> _loadStudent() async {
    final student = await ref.read(studentRepositoryProvider).getStudent(widget.studentId!);
    if (student == null || !mounted) return;

    _nameCtrl.text = student.name;
    _guardianNameCtrl.text = student.guardianName ?? '';
    _guardianPhoneCtrl.text = student.guardianPhone ?? '';
    _studentPhoneCtrl.text = student.studentPhone ?? '';
    _addressCtrl.text = student.address ?? '';
    _schoolCtrl.text = student.school ?? '';
    _classLevelCtrl.text = student.classLevel ?? '';
    _notesCtrl.text = student.notes ?? '';
    _status = student.status;
    _monthlyFeeOverride = student.monthlyFeeOverride;
    _joinedOn = student.joinedOn;
    _existingPhotoPath = student.photoPath;
    _billingDay = 1; // default
    _discountType = 'none';
    _discountValue = 0;

    // Load batch memberships
    // TODO: load from student_batches table

    setState(() {});
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _guardianNameCtrl.dispose();
    _guardianPhoneCtrl.dispose();
    _studentPhoneCtrl.dispose();
    _addressCtrl.dispose();
    _schoolCtrl.dispose();
    _classLevelCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024);
    if (picked != null && mounted) {
      setState(() => _photoFile = File(picked.path));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    // Check duplicate phone
    final phone = _guardianPhoneCtrl.text.trim();
    if (phone.isNotEmpty) {
      final exists = await ref.read(studentRepositoryProvider).phoneExists(phone, excludeId: widget.studentId);
      if (exists && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('A student with this phone number already exists'),
            backgroundColor: AppColors.danger,
          ),
        );
        return;
      }
    }

    setState(() => _isLoading = true);

    final now = DateTime.now();
    final student = Student(
      id: widget.studentId ?? '',
      name: _nameCtrl.text.trim(),
      photoPath: _existingPhotoPath, // TODO: save photo file and store path
      guardianName: _guardianNameCtrl.text.trim().isEmpty ? null : _guardianNameCtrl.text.trim(),
      guardianPhone: phone.isEmpty ? null : phone,
      studentPhone: _studentPhoneCtrl.text.trim().isEmpty ? null : _studentPhoneCtrl.text.trim(),
      address: _addressCtrl.text.trim().isEmpty ? null : _addressCtrl.text.trim(),
      school: _schoolCtrl.text.trim().isEmpty ? null : _schoolCtrl.text.trim(),
      classLevel: _classLevelCtrl.text.trim().isEmpty ? null : _classLevelCtrl.text.trim(),
      joinedOn: _joinedOn,
      status: _status,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      monthlyFeeOverride: _monthlyFeeOverride,
      createdAt: now,
      updatedAt: now,
    );

    try {
      if (widget.studentId == null) {
        final id = await ref.read(studentRepositoryProvider).createStudent(student);
        // TODO: add to selected batches
      } else {
        await ref.read(studentRepositoryProvider).updateStudent(student);
      }
      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.studentId == null ? 'Add Student' : 'Edit Student'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Section: Photo + Basic Info
                  _SectionHeader(title: 'Basic Info'),
                  const SizedBox(height: 12),
                  _PhotoPickerSection(
                    photoFile: _photoFile,
                    existingPhotoPath: _existingPhotoPath,
                    onPick: _pickImage,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Full Name *',
                      hintText: 'e.g. Ayesha Rahman',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Name is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _classLevelCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Class / Grade',
                      hintText: 'e.g. 8th Grade',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _schoolCtrl,
                    decoration: const InputDecoration(
                      labelText: 'School',
                      hintText: 'e.g. Dhanmondi Govt. Boys High School',
                    ),
                  ),
                  const SizedBox(height: 16),
                  _DatePickerField(
                    label: 'Joined On',
                    initialDate: _joinedOn,
                    onChanged: (d) => setState(() => _joinedOn = d),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(value: 'active', child: Text('Active')),
                      DropdownMenuItem(value: 'paused', child: Text('Paused')),
                      DropdownMenuItem(value: 'left', child: Text('Left')),
                    ],
                    onChanged: (v) => setState(() => _status = v!),
                  ),

                  const SizedBox(height: 24),

                  // Section: Guardian Contact
                  _SectionHeader(title: 'Guardian Contact'),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _guardianNameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Guardian Name',
                      hintText: 'e.g. Mr. Rahman',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _guardianPhoneCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Guardian Phone *',
                            hintText: 'e.g. 01712345678',
                          ),
                          keyboardType: TextInputType.phone,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Phone is required';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (_guardianPhoneCtrl.text.isNotEmpty)
                        _QuickActionChip(
                          label: 'Call',
                          icon: Icons.call,
                          onTap: () => _launchPhone(_guardianPhoneCtrl.text),
                        ),
                      if (_guardianPhoneCtrl.text.isNotEmpty)
                        const SizedBox(width: 8),
                      if (_guardianPhoneCtrl.text.isNotEmpty)
                        _QuickActionChip(
                          label: 'WhatsApp',
                          icon: Icons.message,
                          onTap: () => _launchWhatsApp(_guardianPhoneCtrl.text),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _studentPhoneCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Student Phone (optional)',
                      hintText: 'e.g. 01812345678',
                    ),
                    keyboardType: TextInputType.phone,
                  ),

                  const SizedBox(height: 24),

                  // Section: Batches
                  _SectionHeader(title: 'Batch Enrollment'),
                  const SizedBox(height: 12),
                  const Text(
                    'Select batches this student attends',
                    style: TextStyle(color: AppColors.mutedText, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  // TODO: batch multiselect chips loaded from batchesProvider
                  const Text('Batch selection coming soon',
                      style: TextStyle(color: AppColors.mutedText)),

                  const SizedBox(height: 24),

                  // Section: Fee Plan
                  _SectionHeader(title: 'Fee Plan'),
                  const SizedBox(height: 12),
                  const Text(
                    'Override batch default fee if needed',
                    style: TextStyle(color: AppColors.mutedText, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: TextEditingController(
                      text: _monthlyFeeOverride != null
                          ? _monthlyFeeOverride!.toStringAsFixed(0)
                          : '',
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Monthly Fee Override (৳)',
                      hintText: 'Leave blank to use batch default',
                      prefixText: '৳ ',
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (v) {
                      final val = double.tryParse(v);
                      setState(() => _monthlyFeeOverride = val);
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _discountType,
                    decoration: const InputDecoration(labelText: 'Discount Type'),
                    items: const [
                      DropdownMenuItem(value: 'none', child: Text('None')),
                      DropdownMenuItem(value: 'percent', child: Text('Percent (%)')),
                      DropdownMenuItem(value: 'flat', child: Text('Flat (৳)')),
                    ],
                    onChanged: (v) => setState(() => _discountType = v!),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    decoration: InputDecoration(
                      labelText: 'Discount Value',
                      hintText: _discountType == 'percent'
                          ? 'e.g. 10'
                          : 'e.g. 500',
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (v) {
                      setState(() => _discountValue = double.tryParse(v) ?? 0);
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    value: _billingDay,
                    decoration: const InputDecoration(labelText: 'Billing Day'),
                    items: List.generate(28, (i) {
                      final day = i + 1;
                      return DropdownMenuItem(
                        value: day,
                        child: Text('Day $day'),
                      );
                    }),
                    onChanged: (v) => setState(() => _billingDay = v!),
                  ),

                  const SizedBox(height: 24),

                  // Section: Notes
                  _SectionHeader(title: 'Notes'),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Notes',
                      hintText: 'Any additional information',
                    ),
                    maxLines: 3,
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
      ),
      bottomNavigationBar: Container(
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
            onPressed: _save,
            child: const Text('Save Student'),
          ),
        ),
      ),
    );
  }

  void _launchPhone(String phone) async {
    final url = 'tel:$phone';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    }
  }

  void _launchWhatsApp(String phone) async {
    final url = 'https://wa.me/$phone';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 16,
          color: AppColors.primary,
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}

class _PhotoPickerSection extends StatelessWidget {
  const _PhotoPickerSection({
    required this.photoFile,
    required this.existingPhotoPath,
    required this.onPick,
  });

  final File? photoFile;
  final String? existingPhotoPath;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final hasImage = photoFile != null || existingPhotoPath != null;
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: AppColors.border,
            shape: BoxShape.circle,
            image: hasImage
                ? DecorationImage(
                    image: photoFile != null
                        ? FileImage(photoFile!)
                        : FileImage(File(existingPhotoPath!)) as ImageProvider,
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          child: hasImage ? null : const Icon(Icons.person, size: 40, color: AppColors.mutedText),
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.primary,
            child: IconButton(
              icon: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
              onPressed: onPick,
            ),
          ),
        ),
      ],
    );
  }
}

class _DatePickerField extends StatelessWidget {
  const _DatePickerField({
    required this.label,
    required this.initialDate,
    required this.onChanged,
  });

  final String label;
  final DateTime? initialDate;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: initialDate ?? DateTime.now(),
          firstDate: DateTime(2020),
          lastDate: DateTime(2030),
        );
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(initialDate != null
                ? '${initialDate.day.toString().padLeft(2, '0')} ${_monthName(initialDate.month)} ${initialDate.year}'
                : 'Select date'),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );
  }

  String _monthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 11)),
      avatar: Icon(icon, size: 16),
      onPressed: onTap,
    );
  }
}
