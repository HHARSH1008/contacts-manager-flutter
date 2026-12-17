
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../data/datasources/contact_remote_datasource.dart';

final contactRemoteDataSourceProvider =
    Provider<ContactRemoteDataSource>((ref) {
  final dio = ref.watch(dioProvider);

  return ContactRemoteDataSource(dio);
});
