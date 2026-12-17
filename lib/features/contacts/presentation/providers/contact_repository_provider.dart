import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../database/database_provider.dart';
import '../../data/repositories/contact_repository_impl.dart';
import '../../domain/repositories/contact_repository.dart';
import 'contact_remote_provider.dart';

final contactRepositoryProvider = Provider<ContactRepository>((ref) {
  return ContactRepositoryImpl(
    localDataSource: ref.watch(contactLocalDataSourceProvider),
    remoteDataSource: ref.watch(contactRemoteDataSourceProvider),
  );
});
