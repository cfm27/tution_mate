import 'package:intl/intl.dart';

import '../domain/reminder_entities.dart';

/// Fills reminder templates with actual data.
class ReminderTemplateEngine {
  /// Replace all {variables} in a template body with values from context.
  static String fill(String template, ReminderContext ctx) {
    var result = template;

    result = result.replaceAll('{student}', ctx.studentName);
    result = result.replaceAll('{guardian}', ctx.guardianName);
    result = result.replaceAll('{month}', ctx.periodMonth);
    result = result.replaceAll('{amount}', _formatAmount(ctx.amount));
    result = result.replaceAll('{due_date}', _formatDate(ctx.dueDate));
    result = result.replaceAll('{teacher}', ctx.teacherName);
    result = result.replaceAll('{institute}', ctx.instituteName);

    return result;
  }

  /// Extract the set of variable names used in a template.
  static Set<String> extractVariables(String template) {
    final regex = RegExp(r'\{(\w+)\}');
    final matches = regex.allMatches(template);
    return matches.map((m) => m.group(1)!).toSet();
  }

  /// Default templates for each tone and language.
  static Map<String, String> get defaults => {
        // English
        'en-gentle': 'Hi {guardian}, a gentle reminder that {student}\'s fee for {month} (৳{amount}) was due on {due_date}. Please pay at your convenience. Thank you! — {teacher}, {institute}',
        'en-neutral': 'Hello {guardian}, this is a reminder that {student}\'s fee for {month} (৳{amount}) was due on {due_date}. Please arrange payment. — {teacher}, {institute}',
        'en-firm': 'Dear {guardian}, {student}\'s fee for {month} (৳{amount}) was due on {due_date} and is now overdue. Please pay immediately to avoid further late fees. — {teacher}, {institute}',

        // Bengali
        'bn-gentle': 'প্রিয় {guardian}, একটি স্মারক যে {student}-এর {month} মাসের ফি (৳{amount}) {due_date} তারিখে বাকি ছিল। সুবিধামত পরিশোধ করুন। ধন্যবাদ! — {teacher}, {institute}',
        'bn-neutral': 'হ্যালো {guardian}, এটি একটি স্মারক যে {student}-এর {month} মাসের ফি (৳{amount}) {due_date} তারিখে বাকি ছিল। অনুগ্রহ করে পরিশোধ করুন। — {teacher}, {institute}',
        'bn-firm': 'প্রিয় {guardian}, {student}-এর {month} মাসের ফি (৳{amount}) {due_date} তারিখে বাকি ছিল এবং এখন ওভারডিউ। দয়া করে অবিলম্বে পরিশোধ করুন। — {teacher}, {institute}',
      };

  static String _formatAmount(double amount) {
    return amount.toStringAsFixed(0);
  }

  static String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
  }
}
