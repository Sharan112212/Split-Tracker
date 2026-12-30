import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

class AppSettings extends Table {
  IntColumn get id => integer()();
  TextColumn get themeMode => text().withDefault(const Constant('dark'))();
  TextColumn get defaultCurrency => text().withDefault(const Constant('INR'))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class Trips extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime()();
  TextColumn get currencyCode => text().withDefault(const Constant('INR'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class Members extends Table {
  TextColumn get id => text()();
  TextColumn get tripId =>
      text().references(Trips, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  BoolColumn get isSelf => boolean().withDefault(const Constant(false))();
  IntColumn get colorIndex => integer().withDefault(const Constant(0))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class Expenses extends Table {
  TextColumn get id => text()();
  TextColumn get tripId =>
      text().references(Trips, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  IntColumn get amountPaise => integer()();
  TextColumn get category => text()();
  TextColumn get splitType => text()();
  DateTimeColumn get expenseDate => dateTime()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class ExpensePayers extends Table {
  TextColumn get expenseId =>
      text().references(Expenses, #id, onDelete: KeyAction.cascade)();

  /// RESTRICT prevents cascade-deleting payments when attempting to remove a member.
  TextColumn get memberId =>
      text().references(Members, #id, onDelete: KeyAction.restrict)();
  IntColumn get paidPaise => integer()();

  @override
  Set<Column<Object>> get primaryKey =>
      <Column<Object>>{expenseId, memberId};
}

class ExpenseSplits extends Table {
  TextColumn get expenseId =>
      text().references(Expenses, #id, onDelete: KeyAction.cascade)();

  /// RESTRICT prevents cascade-deleting splits when attempting to remove a member.
  TextColumn get memberId =>
      text().references(Members, #id, onDelete: KeyAction.restrict)();
  IntColumn get sharePaise => integer()();
  IntColumn get rawInput => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey =>
      <Column<Object>>{expenseId, memberId};
}

class Settlements extends Table {
  TextColumn get id => text()();
  TextColumn get tripId =>
      text().references(Trips, #id, onDelete: KeyAction.cascade)();

  /// RESTRICT prevents cascade-deleting settlements when attempting to remove a member.
  @ReferenceName('sentSettlements')
  TextColumn get fromMemberId =>
      text().references(Members, #id, onDelete: KeyAction.restrict)();

  /// RESTRICT prevents cascade-deleting settlements when attempting to remove a member.
  @ReferenceName('receivedSettlements')
  TextColumn get toMemberId =>
      text().references(Members, #id, onDelete: KeyAction.restrict)();
  IntColumn get amountPaise => integer()();
  BoolColumn get isPaid => boolean().withDefault(const Constant(true))();
  DateTimeColumn get paidAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DriftDatabase(
  tables: <Type>[
    AppSettings,
    Trips,
    Members,
    Expenses,
    ExpensePayers,
    ExpenseSplits,
    Settlements,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        beforeOpen: (details) async {
          // Enforce foreign keys (including KeyAction.restrict on member FKs).
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'tripsplit');
  }
}
