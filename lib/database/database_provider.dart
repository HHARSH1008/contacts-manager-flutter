
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';
import '../features/contacts/data/datasources/contact_local_datasource.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();

  ref.onDispose(() {
    database.close();
  });

  return database;
});

final contactLocalDataSourceProvider =
    Provider<ContactLocalDataSource>((ref) {
  final database = ref.watch(databaseProvider);

  return ContactLocalDataSource(database);
});

final contactsStreamProvider = StreamProvider((ref) {
  final dataSource = ref.watch(contactLocalDataSourceProvider);

  return dataSource.watchAllContacts();
});

final contactsSearchProvider =
    StreamProvider.family<List<Contact>, String>((ref, query) {
  final dataSource = ref.watch(contactLocalDataSourceProvider);
  return dataSource.searchContacts(query);
});