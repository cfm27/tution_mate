import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../data/reminder_template_engine.dart';
import '../domain/reminder_entities.dart';
import 'reminder_providers.dart';

/// Template editor with live preview.
class TemplateEditorScreen extends ConsumerStatefulWidget {
  const TemplateEditorScreen({super.key, this.templateId});

  final String? templateId;

  @override
  ConsumerState<TemplateEditorScreen> createState() =>
      _TemplateEditorScreenState();
}

class _TemplateEditorScreenState extends ConsumerState<TemplateEditorScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _bodyCtrl;
  late String _language;
  late ReminderTone _tone;
  bool _isActive = true;

  // Sample data for preview
  final _sampleContext = ReminderContext(
    studentName: 'Ayesha Rahman',
    guardianName: 'Mr. Rahman',
    periodMonth: 'January 2026',
    amount: 2500,
    dueDate: DateTime(2026, 1, 15),
    teacherName: 'Mrs. Karim',
    instituteName: 'Bright Minds Coaching',
  );

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _bodyCtrl = TextEditingController();
    _language = 'en';
    _tone = ReminderTone.neutral;
    _isActive = true;
    _loadTemplate();
  }

  Future<void> _loadTemplate() async {
    if (widget.templateId == null) return;
    final repo = ref.read(reminderRepositoryProvider);
    final template = await repo.getTemplate(widget.templateId!);
    if (template != null && mounted) {
      setState(() {
        _nameCtrl.text = template.name;
        _bodyCtrl.text = template.body;
        _language = template.language;
        _tone = template.tone;
        _isActive = template.isActive;
      });
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  };
    super.dispose();
  };
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty || _bodyCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Name and body are required'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    final repo = ref.read(reminderRepositoryProvider);
    final now = DateTime.now();

    if (widget.template != null) {
      await repo.updateTemplate(widget.template!.copyWith(
        name: _nameCtrl.text.trim(),
        language: _language,
        tone: _tone,
        body: _bodyCtrl.text.trim(),
        isActive: _isActive,
        updatedAt: now,
      ));
    } else {
      await repo.createTemplate(ReminderTemplate(
        id: '',
        name: _nameCtrl.text.trim(),
        language: _language,
        tone: _tone,
        body: _bodyCtrl.text.trim(),
        isActive: _isActive,
        createdAt: now,
        updatedAt: now,
      ));
    }

    if (mounted) Navigator.pop(context);
  }

  String get _previewText {
    return ReminderTemplateEngine.fill(_bodyCtrl.text, _sampleContext);
  }

  Set<String> get _usedVariables {
    return ReminderTemplateEngine.extractVariables(_bodyCtrl.text);
  }

  @override
  Widget build(BuildContext context) {
    final allVariables = {
      '{student}', '{guardian}', '{month}', '{amount}',
      '{due_date}', '{teacher}', '{institute}',
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.template == null ? 'New Template' : 'Edit Template'),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Name
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Template Name *',
                    hintText: 'e.g. Gentle Reminder EN',
                  ),
                ),
                const SizedBox(height: 16),

                // Language + Tone
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _language,
                        decoration: const InputDecoration(labelText: 'Language'),
                        items: const [
                          DropdownMenuItem(value: 'en', child: Text('English')),
                          DropdownMenuItem(value: 'bn', child: Text('বাংলা')),
                        ],
                        onChanged: (v) => setState(() => _language = v!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<ReminderTone>(
                        value: _tone,
                        decoration: const InputDecoration(labelText: 'Tone'),
                        items: ReminderTone.values.map((t) {
                          return DropdownMenuItem(
                            value: t,
                            child: Text(t.name[0].toUpperCase() +
                                t.name.substring(1)),
                          );
                        }).toList(),
                        onChanged: (v) => setState(() => _tone = v!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Body template
                const Text('Message Template *',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _bodyCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Hi {guardian}, ...',
                  ),
                  maxLines: 5,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),

                // Available variables
                const Text('Available variables:',
                    style: TextStyle(fontSize: 12, color: AppColors.mutedText)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: allVariables.map((v) {
                    final used = _usedVariables.contains(v);
                    return Chip(
                      label: Text(v,
                          style: TextStyle(
                            fontSize: 11,
                            color: used ? AppColors.primary : AppColors.mutedText,
                          )),
                      backgroundColor: used
                          ? AppColors.primary.withValues(alpha: 0.1)
                          : AppColors.surface,
                      side: BorderSide(
                        color: used ? AppColors.primary : AppColors.border,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),

                // Live preview
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.visibility, color: AppColors.primary, size: 18),
                          const SizedBox(width: 6),
                          Text('Live Preview',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _previewText.isEmpty
                            ? 'Start typing to see preview...'
                            : _previewText,
                        style: const TextStyle(fontSize: 14, height: 1.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Active toggle
                SwitchListTile(
                  title: const Text('Active'),
                  subtitle: const Text('Available for use in reminders'),
                  value: _isActive,
                  onChanged: (v) => setState(() => _isActive = v),
                ),
              ],
            ),
          ),

          // Save button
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
                onPressed: _save,
                child: const Text('Save Template'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
