
import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../../database/app_database.dart';
import '../models/contact_api_model.dart';

class ContactLocalDataSource {
  final AppDatabase database;

  ContactLocalDataSource(this.database);

  // CREATE CONTACT
  Future<int> createContact({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
  }) async {
    return database.transaction(() async {
      final contact = ContactsCompanion.insert(
        firstName: firstName.trim(),
        lastName: lastName.trim(),
        email: email.trim(),
        phone: phone.trim(),
        image: const Value(null),
        remoteId: const Value(null),
        isSynced: const Value(false),
      );

      final localId = await insertContact(contact);

      await database.into(database.syncQueueItems).insert(
        SyncQueueItemsCompanion.insert(
          contactLocalId: Value(localId),
          operation: 'create',
          payload: Value(
            jsonEncode({
              'firstName': firstName.trim(),
              'lastName': lastName.trim(),
              'email': email.trim(),
              'phone': phone.trim(),
            }),
          ),
        ),
      );

      return localId;
    });
  }

  // EDIT CONTACT
  Future<int> editContact({
    required int id,
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
  }) async {
    return database.transaction(() async {
      final existing = await (database.select(database.contacts)
            ..where((table) => table.id.equals(id)))
          .getSingle();

      // Do not edit a contact that is already queued for deletion.
      final pendingDelete = await (database.select(database.syncQueueItems)
            ..where((table) =>
                table.contactLocalId.equals(id) &
                table.operation.equals('delete') &
                table.status.equals('pending')))
          .getSingleOrNull();

      if (pendingDelete != null) {
        throw StateError('This contact is pending deletion.');
      }

      final payload = jsonEncode({
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
      });

      final companion = ContactsCompanion(
        firstName: Value(firstName.trim()),
        lastName: Value(lastName.trim()),
        email: Value(email.trim()),
        phone: Value(phone.trim()),
        isSynced: const Value(false),
        updatedAt: Value(DateTime.now()),
      );

      final result = await updateContact(id, companion);

      if (existing.remoteId == null) {
        // Contact has never been created on the server.
        // Update its existing create operation instead.
        final pendingCreate =
            await (database.select(database.syncQueueItems)
                  ..where((table) =>
                      table.contactLocalId.equals(id) &
                      table.operation.equals('create') &
                      table.status.equals('pending')))
                .getSingleOrNull();

        if (pendingCreate != null) {
          await (database.update(database.syncQueueItems)
                ..where((table) => table.id.equals(pendingCreate.id)))
              .write(
            SyncQueueItemsCompanion(
              payload: Value(payload),
            ),
          );
        } else {
          await database.into(database.syncQueueItems).insert(
            SyncQueueItemsCompanion.insert(
              contactLocalId: Value(id),
              operation: 'create',
              payload: Value(payload),
            ),
          );
        }
      } else {
        // Existing server contact: coalesce pending updates.
        final pendingUpdate =
            await (database.select(database.syncQueueItems)
                  ..where((table) =>
                      table.contactLocalId.equals(id) &
                      table.operation.equals('update') &
                      table.status.equals('pending')))
                .getSingleOrNull();

        if (pendingUpdate != null) {
          await (database.update(database.syncQueueItems)
                ..where((table) => table.id.equals(pendingUpdate.id)))
              .write(
            SyncQueueItemsCompanion(
              payload: Value(payload),
              remoteId: Value(existing.remoteId),
            ),
          );
        } else {
          await database.into(database.syncQueueItems).insert(
            SyncQueueItemsCompanion.insert(
              contactLocalId: Value(id),
              remoteId: Value(existing.remoteId),
              operation: 'update',
              payload: Value(payload),
            ),
          );
        }
      }

      return result;
    });
  }

  // DELETE CONTACT
  Future<int> deleteContact(int id) async {
    return database.transaction(() async {
      final existing = await (database.select(database.contacts)
            ..where((table) => table.id.equals(id)))
          .getSingle();

      if (existing.remoteId == null) {
        // Never synced: remove pending operations.
        await (database.delete(database.syncQueueItems)
              ..where((table) => table.contactLocalId.equals(id)))
            .go();
      } else {
        // Remove pending updates before queuing deletion.
        await (database.delete(database.syncQueueItems)
              ..where((table) =>
                  table.contactLocalId.equals(id) &
                  table.operation.equals('update') &
                  table.status.equals('pending')))
            .go();

        // Queue remote deletion.
        await database.into(database.syncQueueItems).insert(
          SyncQueueItemsCompanion.insert(
            contactLocalId: Value(id),
            remoteId: Value(existing.remoteId),
            operation: 'delete',
            payload: Value(
              jsonEncode({
                'remoteId': existing.remoteId,
              }),
            ),
          ),
        );
      }

      return deleteContactRow(id);
    });
  }

  // DELETE CONTACT ROW WITHOUT CREATING ANOTHER QUEUE ITEM
  Future<int> deleteContactRow(int id) {
    return (database.delete(database.contacts)
          ..where((table) => table.id.equals(id)))
        .go();
  }

  // UPSERT REMOTE CONTACTS
  Future<void> upsertRemoteContacts(
    List<ContactApiModel> remoteContacts,
  ) async {
    await database.transaction(() async {
      for (final remoteContact in remoteContacts) {
        final existingContact =
            await (database.select(database.contacts)
                  ..where((table) =>
                      table.remoteId.equals(remoteContact.id)))
                .getSingleOrNull();

        // Never overwrite locally modified contacts.
        if (existingContact != null &&
            !existingContact.isSynced) {
          continue;
        }

        final contactCompanion = ContactsCompanion.insert(
          remoteId: Value(remoteContact.id),
          firstName: remoteContact.firstName,
          lastName: remoteContact.lastName,
          email: remoteContact.email,
          phone: remoteContact.phone,
          image: Value(remoteContact.image),
          isSynced: const Value(true),
        );

        if (existingContact == null) {
          await insertContact(contactCompanion);
        } else {
          await updateContact(
            existingContact.id,
            contactCompanion,
          );
        }
      }
    });
  }

  // GET ALL CONTACTS
  Stream<List<Contact>> watchAllContacts() {
    return (database.select(database.contacts)
          ..orderBy([
            (table) => OrderingTerm.asc(table.firstName),
          ]))
        .watch();
  }

  // INSERT CONTACT
  Future<int> insertContact(ContactsCompanion contact) {
    return database.into(database.contacts).insert(contact);
  }

  // UPDATE CONTACT
  Future<int> updateContact(
    int id,
    ContactsCompanion contact,
  ) {
    return (database.update(database.contacts)
          ..where((table) => table.id.equals(id)))
        .write(contact);
  }

  // SEARCH CONTACTS
  Stream<List<Contact>> searchContacts(String query) {
    final searchQuery = '%${query.trim()}%';

    return (database.select(database.contacts)
          ..where(
            (table) =>
                table.firstName.like(searchQuery) |
                table.lastName.like(searchQuery) |
                table.email.like(searchQuery),
          ))
        .watch();
  }
}
