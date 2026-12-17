import '../../../../database/app_database.dart' as db;
import '../../domain/entities/contact.dart';
import '../../domain/entities/contact_page.dart';
import '../../domain/repositories/contact_repository.dart';
import '../datasources/contact_local_datasource.dart';
import '../datasources/contact_remote_datasource.dart';

class ContactRepositoryImpl implements ContactRepository {
  final ContactLocalDataSource localDataSource;
  final ContactRemoteDataSource remoteDataSource;

  ContactRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
  });

  @override
  Future<ContactPage> fetchContacts({
    int limit = 20,
    int skip = 0,
  }) async {
    final response = await remoteDataSource.fetchContacts(
      limit: limit,
      skip: skip,
    );

    await localDataSource.upsertRemoteContacts(response.users);

    final contacts = response.users.map((item) {
      return Contact(
        id: item.id,
        remoteId: item.id,
        firstName: item.firstName,
        lastName: item.lastName,
        email: item.email,
        phone: item.phone,
        image: item.image,
        isSynced: true,
      );
    }).toList();

    return ContactPage(
      contacts: contacts,
      total: response.total,
      skip: response.skip,
      limit: response.limit,
    );
  }

  @override
  Stream<List<Contact>> watchAllContacts() {
    return localDataSource.watchAllContacts().map(
      (rows) => rows.map(_mapToEntity).toList(),
    );
  }

  @override
  Stream<List<Contact>> searchContacts(String query) {
    return localDataSource.searchContacts(query).map(
      (rows) => rows.map(_mapToEntity).toList(),
    );
  }

  @override
  Future<int> createContact({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
  }) {
    return localDataSource.createContact(
      firstName: firstName,
      lastName: lastName,
      email: email,
      phone: phone,
    );
  }

  @override
  Future<int> editContact({
    required int id,
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
  }) {
    return localDataSource.editContact(
      id: id,
      firstName: firstName,
      lastName: lastName,
      email: email,
      phone: phone,
    );
  }

  @override
  Future<int> deleteContact(int id) {
    return localDataSource.deleteContact(id);
  }

  Contact _mapToEntity(db.Contact row) {
    return Contact(
      id: row.id,
      remoteId: row.remoteId,
      firstName: row.firstName,
      lastName: row.lastName,
      email: row.email,
      phone: row.phone,
      image: row.image,
      isSynced: row.isSynced,
    );
  }
}
