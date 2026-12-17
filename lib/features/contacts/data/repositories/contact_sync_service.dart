
import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../../database/app_database.dart';
import '../datasources/contact_remote_datasource.dart';

class ContactSyncService {
  final AppDatabase database;
  final ContactRemoteDataSource remoteDataSource;

  ContactSyncService({
    required this.database,
    required this.remoteDataSource,
  });

  bool _isSyncing = false;

  // PROCESS PENDING QUEUE
  Future<void> syncPendingOperations() async {
    if (_isSyncing) return;

    _isSyncing = true;

    try {
      final now = DateTime.now();

      final queueItems =
          await (database.select(database.syncQueueItems)
                ..where(
                  (table) =>
                      (table.status.equals('pending') |
                          table.status.equals('failed')) &
                      (table.nextAttemptAt.isNull() |
                          table.nextAttemptAt.isSmallerOrEqualValue(now)),
                )
                ..orderBy([
                  (table) => OrderingTerm.asc(table.createdAt),
                  (table) => OrderingTerm.asc(table.id),
                ]))
              .get();

      for (final item in queueItems) {
        await _processQueueItem(item);
      }
    } finally {
      _isSyncing = false;
    }
  }

  // PROCESS ONE QUEUE ITEM
  Future<void> _processQueueItem(SyncQueueItem item) async {
    try {
      final payload = item.payload == null
          ? <String, dynamic>{}
          : jsonDecode(item.payload!) as Map<String, dynamic>;

      switch (item.operation) {
        case 'create':
          await _createContact(item, payload);
          break;

        case 'update':
          await _updateContact(item, payload);
          break;

        case 'delete':
          await _deleteContact(item);
          break;

        default:
          throw UnsupportedError(
            'Unknown sync operation: ${item.operation}',
          );
      }

      // Remove successfully completed queue item.
      await (database.delete(database.syncQueueItems)
            ..where((table) => table.id.equals(item.id)))
          .go();
    } catch (error) {
      await _markFailed(item, error);
    }
  }

  // CREATE CONTACT
  Future<void> _createContact(
    SyncQueueItem item,
    Map<String, dynamic> payload,
  ) async {
    final localId = item.contactLocalId;

    if (localId == null) {
      throw StateError(
        'Create operation has no local contact ID.',
      );
    }

    final response =
        await remoteDataSource.createRemoteContact(payload);

    await database.transaction(() async {
      await (database.update(database.contacts)
            ..where((table) => table.id.equals(localId)))
          .write(
        ContactsCompanion(
          remoteId: Value(response.id),
          isSynced: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }

  // UPDATE CONTACT
  Future<void> _updateContact(
    SyncQueueItem item,
    Map<String, dynamic> payload,
  ) async {
    final remoteId = item.remoteId;

    if (remoteId == null) {
      throw StateError(
        'Update operation has no remote ID.',
      );
    }

    await remoteDataSource.updateRemoteContact(
      remoteId,
      payload,
    );

    if (item.contactLocalId != null) {
      // Mark synced only if no newer pending update exists.
      final newerUpdate =
          await (database.select(database.syncQueueItems)
                ..where(
                  (table) =>
                      table.contactLocalId.equals(
                        item.contactLocalId!,
                      ) &
                      table.operation.equals('update') &
                      table.status.equals('pending') &
                      table.id.isBiggerThanValue(item.id),
                ))
              .getSingleOrNull();

      if (newerUpdate == null) {
        await (database.update(database.contacts)
              ..where(
                (table) => table.id.equals(item.contactLocalId!),
              ))
            .write(
          ContactsCompanion(
            isSynced: const Value(true),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }
    }
  }

  // DELETE CONTACT
  Future<void> _deleteContact(SyncQueueItem item) async {
    final remoteId = item.remoteId;

    if (remoteId == null) {
      throw StateError(
        'Delete operation has no remote ID.',
      );
    }

    await remoteDataSource.deleteRemoteContact(remoteId);
  }

  // HANDLE FAILED OPERATIONS
  Future<void> _markFailed(
    SyncQueueItem item,
    Object error,
  ) async {
    final newRetryCount = item.retryCount + 1;

    // Exponential backoff: 2, 4, 8, 16 ... up to 3600 seconds.
    final exponent = newRetryCount.clamp(1, 11);
    final delaySeconds = (1 << exponent).clamp(2, 3600);

    await (database.update(database.syncQueueItems)
          ..where((table) => table.id.equals(item.id)))
        .write(
      SyncQueueItemsCompanion(
        status: const Value('failed'),
        retryCount: Value(newRetryCount),
        nextAttemptAt: Value(
          DateTime.now().add(
            Duration(seconds: delaySeconds),
          ),
        ),
        lastError: Value(error.toString()),
      ),
    );
  }
}
