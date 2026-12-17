
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../database/database_provider.dart';
import '../../data/repositories/contact_sync_service.dart';
import 'contact_remote_provider.dart';

final contactSyncServiceProvider =
    Provider<ContactSyncService>((ref) {
  return ContactSyncService(
    database: ref.watch(databaseProvider),
    remoteDataSource: ref.watch(contactRemoteDataSourceProvider),
  );
});
