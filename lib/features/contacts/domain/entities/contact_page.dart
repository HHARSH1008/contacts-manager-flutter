import 'contact.dart';

class ContactPage {
  final List<Contact> contacts;
  final int total;
  final int skip;
  final int limit;

  const ContactPage({
    required this.contacts,
    required this.total,
    required this.skip,
    required this.limit,
  });
}