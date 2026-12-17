
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'contact_repository_provider.dart';

class ContactPaginationState {
  final int skip;
  final int total;
  final bool isLoading;
  final bool hasMore;
  final String? error;

  const ContactPaginationState({
    this.skip = 0,
    this.total = 0,
    this.isLoading = false,
    this.hasMore = true,
    this.error,
  });

  ContactPaginationState copyWith({
    int? skip,
    int? total,
    bool? isLoading,
    bool? hasMore,
    String? error,
    bool clearError = false,
  }) {
    return ContactPaginationState(
      skip: skip ?? this.skip,
      total: total ?? this.total,
      isLoading: isLoading ?? this.isLoading,
      hasMore: hasMore ?? this.hasMore,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

final contactPaginationProvider =
    NotifierProvider<ContactPaginationController, ContactPaginationState>(
  ContactPaginationController.new,
);

class ContactPaginationController
    extends Notifier<ContactPaginationState> {
  static const int pageSize = 20;

  @override
  ContactPaginationState build() {
    Future.microtask(loadInitial);
    return const ContactPaginationState(isLoading: true);
  }

  Future<void> loadInitial() async {
    if (state.skip > 0 || state.isLoading == false && state.error == null) {
      // Initial loading is allowed only once unless a previous request failed.
      if (state.skip > 0) return;
    }

    state = state.copyWith(
      isLoading: true,
      clearError: true,
    );

    try {
      final repository = ref.read(contactRepositoryProvider);

      final page = await repository.fetchContacts(
        limit: pageSize,
        skip: 0,
      );

      state = ContactPaginationState(
        skip: page.contacts.length,
        total: page.total,
        isLoading: false,
        hasMore: page.contacts.length < page.total,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || !state.hasMore) return;

    state = state.copyWith(
      isLoading: true,
      clearError: true,
    );

    try {
      final repository = ref.read(contactRepositoryProvider);

      final page = await repository.fetchContacts(
        limit: pageSize,
        skip: state.skip,
      );

      final newSkip = state.skip + page.contacts.length;

      state = state.copyWith(
        skip: newSkip,
        total: page.total,
        isLoading: false,
        hasMore: newSkip < page.total,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> refresh() async {
    state = const ContactPaginationState(isLoading: true);

    try {
      final repository = ref.read(contactRepositoryProvider);

      final page = await repository.fetchContacts(
        limit: pageSize,
        skip: 0,
      );

      state = ContactPaginationState(
        skip: page.contacts.length,
        total: page.total,
        hasMore: page.contacts.length < page.total,
      );
    } catch (e) {
      state = ContactPaginationState(
        isLoading: false,
        error: e.toString(),
      );
    }
  }
}
