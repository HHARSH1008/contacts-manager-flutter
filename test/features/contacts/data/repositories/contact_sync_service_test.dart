import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:contacts_manager/database/app_database.dart';
import 'package:contacts_manager/features/contacts/data/datasources/contact_local_datasource.dart';
import 'package:contacts_manager/features/contacts/data/datasources/contact_remote_datasource.dart';
import 'package:contacts_manager/features/contacts/data/models/contact_api_model.dart';
import 'package:contacts_manager/features/contacts/data/repositories/contact_sync_service.dart';

class MockContactRemoteDataSource extends Mock
    implements ContactRemoteDataSource {}

void main() {
  late AppDatabase database;
  late ContactLocalDataSource localDataSource;
  late MockContactRemoteDataSource remoteDataSource;
  late ContactSyncService syncService;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    localDataSource = ContactLocalDataSource(database);
    remoteDataSource = MockContactRemoteDataSource();

    syncService = ContactSyncService(
      database: database,
      remoteDataSource: remoteDataSource,
    );
  });

  tearDown(() async {
    await database.close();
  });

  group('ContactSyncService Tests', () {
    test('Create operation syncs successfully', () async {
      final localId = await localDataSource.createContact(
        firstName: 'Harsh',
        lastName: 'Poriya',
        email: 'harsh@example.com',
        phone: '9876543210',
      );

      when(() => remoteDataSource.createRemoteContact(any()))
          .thenAnswer((_) async => ContactApiModel.fromJson({
                'id': 101,
                'firstName': 'Harsh',
                'lastName': 'Poriya',
                'email': 'harsh@example.com',
                'phone': '9876543210',
                'image': '',
              }));

      await syncService.syncPendingOperations();

      final contact = await (database.select(database.contacts)
            ..where((table) => table.id.equals(localId)))
          .getSingle();

      final queue = await database.select(database.syncQueueItems).get();

      expect(contact.remoteId, 101);
      expect(contact.isSynced, true);
      expect(queue, isEmpty);

      verify(() => remoteDataSource.createRemoteContact(any())).called(1);
    });

    test('Failed API request marks queue item as failed', () async {
      await localDataSource.createContact(
        firstName: 'Harsh',
        lastName: 'Poriya',
        email: 'harsh@example.com',
        phone: '9876543210',
      );

      when(() => remoteDataSource.createRemoteContact(any()))
          .thenThrow(Exception('No internet connection'));

      final beforeSync = DateTime.now();

      await syncService.syncPendingOperations();

      final queue = await database.select(database.syncQueueItems).get();

      expect(queue.length, 1);
      expect(queue.first.status, 'failed');
      expect(queue.first.retryCount, 1);

      final nextAttemptAt = queue.first.nextAttemptAt;
      expect(nextAttemptAt != null, true);

      if (nextAttemptAt != null) {
        expect(nextAttemptAt.isAfter(beforeSync), isTrue);
      }

      expect(queue.first.lastError, contains('No internet connection'));
    });

    test('Update operation syncs successfully', () async {
      final localId = await database.into(database.contacts).insert(
        ContactsCompanion.insert(
          firstName: 'Harsh',
          lastName: 'Poriya',
          email: 'harsh@example.com',
          phone: '9876543210',
          remoteId: const Value(101),
          isSynced: const Value(false),
        ),
      );

      await database.into(database.syncQueueItems).insert(
        SyncQueueItemsCompanion.insert(
          contactLocalId: Value(localId),
          remoteId: const Value(101),
          operation: 'update',
          payload: Value(jsonEncode({
            'firstName': 'Harsh Updated',
            'lastName': 'Poriya',
            'email': 'updated@example.com',
            'phone': '9876543210',
          })),
        ),
      );

      when(() => remoteDataSource.updateRemoteContact(101, any()))
          .thenAnswer((_) async => ContactApiModel.fromJson({
                'id': 101,
                'firstName': 'Harsh Updated',
                'lastName': 'Poriya',
                'email': 'updated@example.com',
                'phone': '9876543210',
                'image': '',
              }));

      await syncService.syncPendingOperations();

      final contact = await (database.select(database.contacts)
            ..where((table) => table.id.equals(localId)))
          .getSingle();

      final queue = await database.select(database.syncQueueItems).get();

      expect(contact.isSynced, true);
      expect(queue, isEmpty);

      verify(() => remoteDataSource.updateRemoteContact(101, any())).called(1);
    });

    test('Delete operation syncs successfully', () async {
      await database.into(database.syncQueueItems).insert(
        SyncQueueItemsCompanion.insert(
          remoteId: const Value(101),
          operation: 'delete',
        ),
      );

      when(() => remoteDataSource.deleteRemoteContact(101))
          .thenAnswer((_) async {});

      await syncService.syncPendingOperations();

      final queue = await database.select(database.syncQueueItems).get();

      expect(queue, isEmpty);

      verify(() => remoteDataSource.deleteRemoteContact(101)).called(1);
    });
  });
}

