
import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'contact_sync_service_provider.dart';

final connectivitySyncProvider = Provider<void>((ref) {
  final connectivity = Connectivity();

  Future<void> syncIfConnected(
    List<ConnectivityResult> results,
  ) async {
    final isConnected = results.any(
      (result) => result != ConnectivityResult.none,
    );

    if (isConnected) {
      await ref
          .read(contactSyncServiceProvider)
          .syncPendingOperations();
    }
  }

  // Listen for internet connection changes.
  final subscription = connectivity.onConnectivityChanged.listen(
    (results) {
      unawaited(syncIfConnected(results));
    },
  );

  // Check connectivity when the provider starts.
  Future<void> checkInitialConnection() async {
    try {
      final results = await connectivity.checkConnectivity();
      await syncIfConnected(results);
    } catch (error) {
      // Keep pending operations safe if connectivity check fails.
    }
  }

  unawaited(checkInitialConnection());

  ref.onDispose(() {
    subscription.cancel();
  });
});
