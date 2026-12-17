
import 'package:dio/dio.dart';

import '../models/contact_api_model.dart';

class ContactRemoteDataSource {
  final Dio dio;

  ContactRemoteDataSource(this.dio);

  // FETCH CONTACTS
  Future<ContactPageModel> fetchContacts({
    int limit = 20,
    int skip = 0,
  }) async {
    try {
      final response = await dio.get(
        '/users',
        queryParameters: {
          'limit': limit,
          'skip': skip,
        },
      );

      return ContactPageModel.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException {
      rethrow;
    } catch (e) {
      throw Exception('Failed to fetch contacts: $e');
    }
  }

  // CREATE CONTACT ON SERVER
  Future<ContactApiModel> createRemoteContact(
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await dio.post(
        '/users/add',
        data: payload,
      );

      return ContactApiModel.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException {
      rethrow;
    } catch (e) {
      throw Exception('Failed to create remote contact: $e');
    }
  }

  // UPDATE CONTACT ON SERVER
  Future<ContactApiModel> updateRemoteContact(
    int remoteId,
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await dio.put(
        '/users/$remoteId',
        data: payload,
      );

      return ContactApiModel.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException {
      rethrow;
    } catch (e) {
      throw Exception('Failed to update remote contact: $e');
    }
  }

  // DELETE CONTACT ON SERVER
  Future<void> deleteRemoteContact(int remoteId) async {
    try {
      await dio.delete('/users/$remoteId');
    } on DioException {
      rethrow;
    } catch (e) {
      throw Exception('Failed to delete remote contact: $e');
    }
  }
}
