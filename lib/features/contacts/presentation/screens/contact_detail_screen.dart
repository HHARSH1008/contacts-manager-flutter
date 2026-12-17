
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../database/app_database.dart';
import '../../../../database/database_provider.dart';
import 'edit_contact_screen.dart';

class ContactDetailScreen extends ConsumerWidget {
  final Contact contact;

  const ContactDetailScreen({
    super.key,
    required this.contact,
  });

  Future<void> _editContact(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => EditContactScreen(
          contact: contact,
        ),
      ),
    );

    if (result == true && context.mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _deleteContact(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Contact?'),
          content: Text(
            'Are you sure you want to delete '
            '${contact.firstName} ${contact.lastName}?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(contactLocalDataSourceProvider)
          .deleteContact(contact.id);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Contact deleted successfully'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete contact: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fullName =
        '${contact.firstName} ${contact.lastName}'.trim();

    final hasImage =
        contact.image != null && contact.image!.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Contact Details'),
        actions: [
          IconButton(
            onPressed: () => _editContact(context, ref),
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Contact',
          ),
          IconButton(
            onPressed: () => _deleteContact(context, ref),
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete Contact',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 25),

            CircleAvatar(
              radius: 55,
              backgroundImage:
                  hasImage ? NetworkImage(contact.image!) : null,
              child: !hasImage
                  ? Text(
                      contact.firstName.isNotEmpty
                          ? contact.firstName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(fontSize: 35),
                    )
                  : null,
            ),

            const SizedBox(height: 20),

            Text(
              fullName.isEmpty ? 'Unknown Contact' : fullName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 30),

            _detailTile(
              icon: Icons.email_outlined,
              title: 'Email',
              value: contact.email,
            ),

            _detailTile(
              icon: Icons.phone_outlined,
              title: 'Phone',
              value: contact.phone,
            ),

            _detailTile(
              icon: Icons.person_outline,
              title: 'First Name',
              value: contact.firstName,
            ),

            _detailTile(
              icon: Icons.person_outline,
              title: 'Last Name',
              value: contact.lastName,
            ),

            _detailTile(
              icon: Icons.sync,
              title: 'Sync Status',
              value: contact.isSynced ? 'Synced' : 'Pending',
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailTile({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(
          value.isEmpty ? 'Not available' : value,
        ),
      ),
    );
  }
}
