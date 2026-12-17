
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:contacts_manager/database/app_database.dart';
import 'package:contacts_manager/features/contacts/data/datasources/contact_local_datasource.dart';

void main() {
  late AppDatabase database;
  late ContactLocalDataSource dataSource;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    dataSource = ContactLocalDataSource(database);
  });

  tearDown(() async {
    await database.close();
  });

  group('ContactLocalDataSource Tests', () {
    test('Create contact and add create operation to queue', () async {
      final id = await dataSource.createContact(
        firstName: 'Harsh',
        lastName: 'Poriya',
        email: 'harsh@example.com',
        phone: '9876543210',
      );

      final contact = await (database.select(database.contacts)
            ..where((table) => table.id.equals(id)))
          .getSingle();

      final queue = await database.select(database.syncQueueItems).get();

      expect(contact.firstName, 'Harsh');
      expect(contact.isSynced, false);
      expect(contact.remoteId, isNull);

      expect(queue.length, 1);
      expect(queue.first.operation, 'create');
      expect(queue.first.status, 'pending');
    });

    test('Edit unsynced contact updates existing create payload', () async {
      final id = await dataSource.createContact(
        firstName: 'Harsh',
        lastName: 'Poriya',
        email: 'old@example.com',
        phone: '9876543210',
      );

      await dataSource.editContact(
        id: id,
        firstName: 'Harsh Updated',
        lastName: 'Poriya',
        email: 'new@example.com',
        phone: '9876543211',
      );

      final contact = await (database.select(database.contacts)
            ..where((table) => table.id.equals(id)))
          .getSingle();

      final queue = await database.select(database.syncQueueItems).get();

      final payload =
          jsonDecode(queue.first.payload!) as Map<String, dynamic>;

      expect(contact.firstName, 'Harsh Updated');
      expect(contact.email, 'new@example.com');

      // Edit should update the existing create operation.
      expect(queue.length, 1);
      expect(queue.first.operation, 'create');
      expect(payload['email'], 'new@example.com');
    });

    test('Delete unsynced contact removes contact and queue', () async {
      final id = await dataSource.createContact(
        firstName: 'Harsh',
        lastName: 'Poriya',
        email: 'harsh@example.com',
        phone: '9876543210',
      );

      await dataSource.deleteContact(id);

      final contacts = await database.select(database.contacts).get();
      final queue = await database.select(database.syncQueueItems).get();

      expect(contacts, isEmpty);
      expect(queue, isEmpty);
    });

    test('Search contacts by email', () async {
      await dataSource.createContact(
        firstName: 'Harsh',
        lastName: 'Poriya',
        email: 'harsh@example.com',
        phone: '9876543210',
      );

      final results = await dataSource.searchContacts('harsh@example.com').first;

      expect(results.length, 1);
      expect(results.first.firstName, 'Harsh');
    });
  });
}
