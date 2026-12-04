import 'package:drift/drift.dart';

// ─── Teacher Profile ───────────────────────────────────────────────
class TeacherProfiles extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get phone => text().nullable()();
  TextColumn get instituteName => text().nullable()();
  TextColumn get logoPath => text().nullable()();
  TextColumn get currency => text().withDefault(const Constant('BDT'))();
  TextColumn get language => text().withDefault(const Constant('en'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

// ─── Batches ───────────────────────────────────────────────────────
class Batches extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get subject => text().nullable()();
  TextColumn get classLevel => text().nullable()();
  TextColumn get scheduleDays => text().nullable()(); // comma-separated
  TextColumn get startTime => text().nullable()(); // HH:mm
  TextColumn get endTime => text().nullable()(); // HH:mm
  RealColumn get defaultMonthlyFee => real().withDefault(const Constant(0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get billingMode => text().withDefault(const Constant('monthlyFixed'))();
  RealColumn get perClassFee => real().withDefault(const Constant(0))();
  IntColumn get minClassesPerMonth => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

// ─── Students ──────────────────────────────────────────────────────
class Students extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get photoPath => text().nullable()();
  TextColumn get guardianName => text().nullable()();
  TextColumn get guardianPhone => text().nullable()();
  TextColumn get studentPhone => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get school => text().nullable()();
  TextColumn get classLevel => text().nullable()();
  DateTimeColumn get joinedOn => dateTime().nullable()();
  TextColumn get status => text().withDefault(const Constant('active'))();
  TextColumn get notes => text().nullable()();
  RealColumn get monthlyFeeOverride => real().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

// ─── Student-Batch (many-to-many) ──────────────────────────────────
class StudentBatches extends Table {
  TextColumn get studentId => text().references(Students, #id)();
  TextColumn get batchId => text().references(Batches, #id)();

  @override
  Set<Column> get primaryKey => {studentId, batchId};
}

// ─── Fee Plans ─────────────────────────────────────────────────────
class FeePlans extends Table {
  TextColumn get id => text()();
  TextColumn get studentId => text().references(Students, #id)();
  TextColumn get frequency => text().withDefault(const Constant('monthly'))();
  RealColumn get amount => real()();
  IntColumn get billingDay => integer().withDefault(const Constant(1))();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime().nullable()();
  TextColumn get discountType => text().withDefault(const Constant('none'))();
  RealColumn get discountValue => real().withDefault(const Constant(0))();
  BoolColumn get isSiblingDiscount => boolean().withDefault(const Constant(false))();
  BoolColumn get isScholarship => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// ─── Invoices ──────────────────────────────────────────────────────
class Invoices extends Table {
  TextColumn get id => text()();
  TextColumn get studentId => text().references(Students, #id)();
  TextColumn get periodMonth => text()(); // YYYY-MM
  TextColumn get title => text()();
  RealColumn get amount => real()();
  RealColumn get discount => real().withDefault(const Constant(0))();
  RealColumn get lateFee => real().withDefault(const Constant(0))();
  DateTimeColumn get dueDate => dateTime()();
  DateTimeColumn get paidDate => dateTime().nullable()();
  TextColumn get status => text().withDefault(const Constant('unpaid'))();
  TextColumn get voidReason => text().nullable()();
  DateTimeColumn get voidedAt => dateTime().nullable()();
  TextColumn get voidedBy => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// ─── Payments ──────────────────────────────────────────────────────
class Payments extends Table {
  TextColumn get id => text()();
  TextColumn get invoiceId => text().nullable().references(Invoices, #id)();
  TextColumn get studentId => text().references(Students, #id)();
  RealColumn get amount => real()();
  TextColumn get method => text().withDefault(const Constant('cash'))();
  TextColumn get referenceNo => text().nullable()();
  DateTimeColumn get paidOn => dateTime()();
  TextColumn get note => text().nullable()();
  TextColumn get receiptNo => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('normal'))();
  TextColumn get reversedReason => text().nullable()();
  DateTimeColumn get reversedAt => dateTime().nullable()();
  TextColumn get reversedBy => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// ─── Attendance ────────────────────────────────────────────────────
class Attendances extends Table {
  TextColumn get id => text()();
  TextColumn get studentId => text().references(Students, #id)();
  TextColumn get batchId => text().references(Batches, #id)();
  DateTimeColumn get date => dateTime()();
  TextColumn get status => text().withDefault(const Constant('present'))();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// ─── Expenses ──────────────────────────────────────────────────────
class Expenses extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  RealColumn get amount => real()();
  DateTimeColumn get date => dateTime()();
  TextColumn get category => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// ─── Reminders Log ─────────────────────────────────────────────────
class RemindersLog extends Table {
  TextColumn get id => text()();
  TextColumn get studentId => text().references(Students, #id)();
  TextColumn get invoiceId => text().nullable().references(Invoices, #id)();
  TextColumn get channel => text()();
  DateTimeColumn get sentAt => dateTime()();
  TextColumn get message => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// ─── Advance Payments (credits) ────────────────────────────────────
class AdvancePayments extends Table {
  TextColumn get id => text()();
  TextColumn get studentId => text().references(Students, #id)();
  RealColumn get amount => real()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// ─── Late Fee Config ───────────────────────────────────────────────
class LateFeeConfigs extends Table {
  TextColumn get id => text()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  IntColumn get graceDays => integer().withDefault(const Constant(0))();
  TextColumn get lateFeeType => text().withDefault(const Constant('flat'))();
  RealColumn get flatAmount => real().withDefault(const Constant(0))();
  RealColumn get perDayAmount => real().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// ─── Reminder Templates ────────────────────────────────────────────
class ReminderTemplates extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get language => text().withDefault(const Constant('en'))();
  TextColumn get tone => text().withDefault(const Constant('neutral'))();
  TextColumn get body => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}
