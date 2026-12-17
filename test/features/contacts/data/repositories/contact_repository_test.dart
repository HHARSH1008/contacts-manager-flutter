import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:contacts_manager/features/contacts/data/datasources/contact_local_datasource.dart';
import 'package:contacts_manager/features/contacts/data/datasources/contact_remote_datasource.dart';
import 'package:contacts_manager/features/contacts/data/models/contact_api_model.dart';
import 'package:contacts_manager/features/contacts/data/repositories/contact_repository_impl.dart';

class MockLocalDataSource extends Mock
    implements ContactLocalDataSource {}

class MockRemoteDataSource extends Mock
    implements ContactRemoteDataSource {}

void main() {
  late MockLocalDataSource localDataSource;
  late MockRemoteDataSource remoteDataSource;
  late ContactRepositoryImpl repository;

  setUp(() {
    localDataSource = MockLocalDataSource();
    remoteDataSource = MockRemoteDataSource();

    repository = ContactRepositoryImpl(
      localDataSource: localDataSource,
      remoteDataSource: remoteDataSource,
    );
  });

  group('ContactRepositoryImpl', () {
    test('fetchContacts returns API contacts and saves them locally',
        () async {
      final apiContacts = [
        const ContactApiModel(
          id: 1,
          firstName: 'John',
          lastName: 'Smith',
          email: 'john@example.com',
          phone: '9000000001',
          image: '',
        ),
        const ContactApiModel(
          id: 2,
          firstName: 'Jane',
          lastName: 'Doe',
          email: 'jane@example.com',
          phone: '9000000002',
          image: '',
        ),
      ];

      final apiPage = ContactPageModel(
        users: apiContacts,
        total: 100,
        skip: 0,
        limit: 20,
      );

      when(() => remoteDataSource.fetchContacts(
            limit: 20,
            skip: 0,
          )).thenAnswer((_) async => apiPage);

      when(() => localDataSource.upsertRemoteContacts(apiContacts))
          .thenAnswer((_) async {});

      final result = await repository.fetchContacts();

      expect(result.contacts.length, 2);
      expect(result.total, 100);
      expect(result.contacts.first.firstName, 'John');
      expect(result.contacts.first.email, 'john@example.com');

      verify(() => localDataSource.upsertRemoteContacts(apiContacts))
          .called(1);
    });

    test('fetchContacts throws when remote API fails', () async {
      when(() => remoteDataSource.fetchContacts(
            limit: 20,
            skip: 0,
          )).thenThrow(Exception('Network error'));

      await expectLater(
        repository.fetchContacts(),
        throwsA(isA<Exception>()),
      );

      verifyNever(() => localDataSource.upsertRemoteContacts(any()));
    });

    test('createContact delegates to local datasource', () async {
      when(() => localDataSource.createContact(
            firstName: 'John',
            lastName: 'Smith',
            email: 'john@example.com',
            phone: '9000000001',
          )).thenAnswer((_) async => 10);

      final result = await repository.createContact(
        firstName: 'John',
        lastName: 'Smith',
        email: 'john@example.com',
        phone: '9000000001',
      );

      expect(result, 10);
      verify(() => localDataSource.createContact(
            firstName: 'John',
            lastName: 'Smith',
            email: 'john@example.com',
            phone: '9000000001',
          )).called(1);
    });

    test('editContact delegates to local datasource', () async {
      when(() => localDataSource.editContact(
            id: 10,
            firstName: 'Updated',
            lastName: 'User',
            email: 'updated@example.com',
            phone: '9000000003',
          )).thenAnswer((_) async => 10);

      final result = await repository.editContact(
        id: 10,
        firstName: 'Updated',
        lastName: 'User',
        email: 'updated@example.com',
        phone: '9000000003',
      );

      expect(result, 10);
      verify(() => localDataSource.editContact(
            id: 10,
            firstName: 'Updated',
            lastName: 'User',
            email: 'updated@example.com',
            phone: '9000000003',
          )).called(1);
    });

    test('deleteContact delegates to local datasource', () async {
      when(() => localDataSource.deleteContact(10))
          .thenAnswer((_) async => 1);

      final result = await repository.deleteContact(10);

      expect(result, 1);
      verify(() => localDataSource.deleteContact(10)).called(1);
    });
  });
}
