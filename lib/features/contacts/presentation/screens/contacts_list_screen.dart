
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../database/database_provider.dart';
import '../providers/contact_pagination_provider.dart';
import '../providers/connectivity_sync_provider.dart';
import 'contact_detail_screen.dart';
import 'create_contact_screen.dart';

class ContactsListScreen extends ConsumerStatefulWidget {
  const ContactsListScreen({super.key});

  @override
  ConsumerState<ContactsListScreen> createState() =>
      _ContactsListScreenState();
}

class _ContactsListScreenState
    extends ConsumerState<ContactsListScreen> {
  final ScrollController _scrollController = ScrollController();

  final TextEditingController _searchController =
      TextEditingController();

  Timer? _debounceTimer;

  String _debouncedQuery = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();

    _debounceTimer = Timer(
      const Duration(milliseconds: 350),
      () {
        if (mounted) {
          setState(() {
            _debouncedQuery = value.trim();
          });
        }
      },
    );
  }

  void _onScroll() {
    if (_debouncedQuery.isNotEmpty) return;

    if (!_scrollController.hasClients) return;

    if (_scrollController.position.extentAfter < 300) {
      ref.read(contactPaginationProvider.notifier).loadMore();
    }
  }

  void _clearSearch() {
    _debounceTimer?.cancel();
    _searchController.clear();

    setState(() {
      _debouncedQuery = '';
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();

    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Start automatic connectivity listener.
    ref.watch(connectivitySyncProvider);

    // Watch pagination state separately.
    final pagination = ref.watch(contactPaginationProvider);

    // Watch local database contacts.
    final contactsAsync = _debouncedQuery.isEmpty
        ? ref.watch(contactsStreamProvider)
        : ref.watch(contactsSearchProvider(_debouncedQuery));

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Contacts'),
        actions: [
          IconButton(
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      const CreateContactScreen(),
                ),
              );
            },
            icon: const Icon(Icons.add),
            tooltip: 'Add Contact',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search by name or email...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        onPressed: _clearSearch,
                        icon: const Icon(Icons.clear),
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          Expanded(
            child: contactsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(),
              ),
              error: (error, stackTrace) => Center(
                child: Text('Database Error: $error'),
              ),
              data: (contacts) {
                if (contacts.isEmpty) {
                  if (_debouncedQuery.isNotEmpty) {
                    return const Center(
                      child: Text('No matching contacts found'),
                    );
                  }

                  if (pagination.isLoading) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (pagination.error != null) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.cloud_off,
                              size: 50,
                              color: Colors.red,
                            ),
                            const SizedBox(height: 12),
                            const Text('Unable to load contacts'),
                            const SizedBox(height: 8),
                            Text(
                              pagination.error!,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: () {
                                ref
                                    .read(
                                      contactPaginationProvider.notifier,
                                    )
                                    .loadInitial();
                              },
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return const Center(
                    child: Text('No Contacts Yet'),
                  );
                }

                return RefreshIndicator(
                  onRefresh: _debouncedQuery.isEmpty
                      ? () {
                          return ref
                              .read(
                                contactPaginationProvider.notifier,
                              )
                              .refresh();
                        }
                      : () async {
                          ref.invalidate(
                            contactsSearchProvider(_debouncedQuery),
                          );
                        },
                  child: ListView.builder(
                    controller: _debouncedQuery.isEmpty
                        ? _scrollController
                        : null,
                    physics:
                        const AlwaysScrollableScrollPhysics(),
                    itemCount: contacts.length +
                        (_debouncedQuery.isEmpty &&
                                (pagination.hasMore ||
                                    pagination.isLoading ||
                                    pagination.error != null)
                            ? 1
                            : 0),
                    itemBuilder: (context, index) {
                      if (index == contacts.length) {
                        if (pagination.error != null) {
                          return Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                const Text(
                                  'Could not load more contacts',
                                ),
                                TextButton(
                                  onPressed: () {
                                    ref
                                        .read(
                                          contactPaginationProvider
                                              .notifier,
                                        )
                                        .loadMore();
                                  },
                                  child: const Text('Try again'),
                                ),
                              ],
                            ),
                          );
                        }

                        if (pagination.isLoading) {
                          return const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }

                        return const SizedBox(height: 16);
                      }

                      final contact = contacts[index];

                      return ListTile(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  ContactDetailScreen(
                                contact: contact,
                              ),
                            ),
                          );
                        },
                        leading: CircleAvatar(
                          backgroundImage:
                              contact.image != null &&
                                      contact.image!.isNotEmpty
                                  ? NetworkImage(contact.image!)
                                  : null,
                          child: contact.image == null ||
                                  contact.image!.isEmpty
                              ? Text(
                                  contact.firstName.isNotEmpty
                                      ? contact.firstName[0]
                                          .toUpperCase()
                                      : '?',
                                )
                              : null,
                        ),
                        title: Text(
                          '${contact.firstName} ${contact.lastName}',
                        ),
                        subtitle: Text(contact.email),
                        trailing: const Icon(
                          Icons.chevron_right,
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
