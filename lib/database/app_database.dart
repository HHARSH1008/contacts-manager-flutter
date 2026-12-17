
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

// Contacts Table
class Contacts extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get remoteId => integer().nullable()();

  TextColumn get firstName => text()();

  TextColumn get lastName => text()();

  TextColumn get email => text()();

  TextColumn get phone => text()();

  TextColumn get image => text().nullable()();

  BoolColumn get isSynced =>
      boolean().withDefault(const Constant(true))();

  DateTimeColumn get updatedAt =>
      dateTime().withDefault(currentDateAndTime)();
}

// Sync Queue Table
class SyncQueueItems extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get contactLocalId => integer().nullable()();

  IntColumn get remoteId => integer().nullable()();

  TextColumn get operation => text()();

  TextColumn get payload => text().nullable()();

  TextColumn get status =>
      text().withDefault(const Constant('pending'))();

  IntColumn get retryCount =>
      integer().withDefault(const Constant(0))();

  DateTimeColumn get nextAttemptAt => dateTime().nullable()();

  TextColumn get lastError => text().nullable()();

  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
}

// Database
@DriftDatabase(
  tables: [
    Contacts,
    SyncQueueItems,
  ],
)
class AppDatabase extends _$AppDatabase {
  // Normal application database
  AppDatabase()
      : super(
          driftDatabase(
            name: 'contacts_db',
            web: DriftWebOptions(
              sqlite3Wasm: Uri.parse('sqlite3.wasm'),
              driftWorker: Uri.parse('drift_worker.js'),
            ),
          ),
        );

  // Testing database constructor
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

  // Database Migration
  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(syncQueueItems);
          }
        },
      );
}
