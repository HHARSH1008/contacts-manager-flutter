import '../entities/contact.dart';
import '../entities/contact_page.dart';

abstract class ContactRepository {
  Future<ContactPage> fetchContacts({
    int limit = 20,
    int skip = 0,
  });

  Stream<List<Contact>> watchAllContacts();

  Stream<List<Contact>> searchContacts(String query);

  Future<int> createContact({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
  });

  Future<int> editContact({
    required int id,
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
  });

  Future<int> deleteContact(int id);
}
