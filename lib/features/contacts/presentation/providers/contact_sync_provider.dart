
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../database/database_provider.dart';
import 'contact_remote_provider.dart';

final initialContactsSyncProvider = FutureProvider<void>((ref) async {
  final remoteDataSource = ref.watch(contactRemoteDataSourceProvider);
  final localDataSource = ref.watch(contactLocalDataSourceProvider);

  final contactPage = await remoteDataSource.fetchContacts(
    limit: 20,
    skip: 0,
  );

  await localDataSource.upsertRemoteContacts(contactPage.users);
});
