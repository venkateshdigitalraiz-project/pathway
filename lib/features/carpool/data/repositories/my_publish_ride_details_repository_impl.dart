import 'dart:convert';
import 'dart:io';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/storage/auth_local_storage.dart';
import '../../../../core/utils/api_logger.dart';
import '../../domain/entities/my_publish_ride_details_entity.dart';
import '../../domain/repositories/my_publish_ride_details_repository.dart';
import '../models/my_publish_ride_details_model.dart';

class MyPublishRideDetailsRepositoryImpl
    implements MyPublishRideDetailsRepository {
  static final MyPublishRideDetailsRepositoryImpl _instance =
      MyPublishRideDetailsRepositoryImpl._internal();

  factory MyPublishRideDetailsRepositoryImpl() => _instance;

  MyPublishRideDetailsRepositoryImpl._internal();

  @override
  Future<MyPublishRideDetailsEntity> getPublishRideDetails(String rideId) async {
    final endpoint = ApiEndpoints.rideDetails(rideId);
    final uri = Uri.parse(endpoint);

    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    try {
      final storage = AuthLocalStorage();
      await storage.init();
      final token = await storage.getAccessTokenAsync();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      ApiLogger.logRequest(
        title: 'GET_PUBLISH_RIDE_DETAILS',
        url: uri.toString(),
        method: 'GET',
        body: '',
        headers: headers,
      );

      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 10);

      final request = await client.getUrl(uri).timeout(
        const Duration(seconds: 10),
      );
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      if (token != null && token.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }

      final response = await request.close().timeout(
        const Duration(seconds: 10),
      );
      final body = await response.transform(utf8.decoder).join();

      ApiLogger.logResponse(
        title: 'GET_PUBLISH_RIDE_DETAILS',
        url: uri.toString(),
        statusCode: response.statusCode,
        responseBody: body,
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(body);
        if (decoded is Map<String, dynamic>) {
          return MyPublishRideDetailsModel.fromJson(decoded);
        }
      } else {
        String errorMsg = 'Failed to load ride details (${response.statusCode})';
        try {
          final decoded = jsonDecode(body);
          if (decoded is Map && decoded['message'] != null) {
            errorMsg = decoded['message'].toString();
          }
        } catch (_) {}
        throw Exception(errorMsg);
      }
    } catch (e) {
      ApiLogger.logError(
        title: 'GET_PUBLISH_RIDE_DETAILS',
        url: endpoint,
        error: e,
      );
      rethrow;
    }

    throw Exception('Unable to fetch ride details');
  }

  @override
  Future<bool> verifyPickupOtp({
    required String bookingId,
    required String otp,
  }) async {
    final endpoint = ApiEndpoints.verifyBookingOtp(bookingId);
    final uri = Uri.parse(endpoint);
    final int? otpValue = int.tryParse(otp.trim());
    final payload = jsonEncode({'otp': otpValue ?? otp.trim()});
    final bodyBytes = utf8.encode(payload);

    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    try {
      final storage = AuthLocalStorage();
      await storage.init();
      final token = await storage.getAccessTokenAsync();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      ApiLogger.logRequest(
        title: 'VERIFY_PICKUP_OTP',
        url: uri.toString(),
        method: 'POST',
        body: payload,
        headers: headers,
      );

      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 10);

      final request = await client.postUrl(uri).timeout(
        const Duration(seconds: 10),
      );
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      if (token != null && token.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      request.contentLength = bodyBytes.length;
      request.add(bodyBytes);

      final response = await request.close().timeout(
        const Duration(seconds: 10),
      );
      final body = await response.transform(utf8.decoder).join();

      ApiLogger.logResponse(
        title: 'VERIFY_PICKUP_OTP',
        url: uri.toString(),
        statusCode: response.statusCode,
        responseBody: body,
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return true;
      }

      String errorMsg = 'OTP verification failed (${response.statusCode})';
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map) {
          final msg = decoded['message'] ?? decoded['error'];
          if (msg != null && msg.toString().trim().isNotEmpty) {
            errorMsg = msg.toString();
          }
        }
      } catch (_) {}
      throw Exception(errorMsg);
    } catch (e) {
      ApiLogger.logError(
        title: 'VERIFY_PICKUP_OTP',
        url: endpoint,
        error: e,
      );
      rethrow;
    }
  }

  @override
  Future<String> startRide(String rideId) {
    return _postRideAction(
      title: 'START_RIDE',
      endpoint: ApiEndpoints.startRide(rideId),
      defaultSuccessMessage: 'Ride started successfully!',
      defaultErrorMessage: 'Failed to start ride',
    );
  }

  @override
  Future<String> completeRide(String rideId) {
    return _postRideAction(
      title: 'COMPLETE_RIDE',
      endpoint: ApiEndpoints.completeRide(rideId),
      defaultSuccessMessage: 'Ride completed successfully!',
      defaultErrorMessage: 'Failed to complete ride',
    );
  }

  Future<String> _postRideAction({
    required String title,
    required String endpoint,
    required String defaultSuccessMessage,
    required String defaultErrorMessage,
  }) async {
    final uri = Uri.parse(endpoint);
    const payload = '{}';
    final bodyBytes = utf8.encode(payload);

    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    try {
      final storage = AuthLocalStorage();
      await storage.init();
      final token = await storage.getAccessTokenAsync();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      ApiLogger.logRequest(
        title: title,
        url: uri.toString(),
        method: 'POST',
        body: payload,
        headers: headers,
      );

      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 10);

      final request = await client.postUrl(uri).timeout(
        const Duration(seconds: 10),
      );
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      if (token != null && token.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      request.contentLength = bodyBytes.length;
      request.add(bodyBytes);

      final response = await request.close().timeout(
        const Duration(seconds: 10),
      );
      final body = await response.transform(utf8.decoder).join();

      ApiLogger.logResponse(
        title: title,
        url: uri.toString(),
        statusCode: response.statusCode,
        responseBody: body,
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        try {
          final decoded = jsonDecode(body);
          if (decoded is Map &&
              decoded['message'] != null &&
              decoded['message'].toString().trim().isNotEmpty) {
            return decoded['message'].toString().trim();
          }
        } catch (_) {}
        return defaultSuccessMessage;
      }

      String errorMsg = '$defaultErrorMessage (${response.statusCode})';
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map) {
          final msg = decoded['message'] ?? decoded['error'];
          if (msg != null && msg.toString().trim().isNotEmpty) {
            errorMsg = msg.toString();
          }
        }
      } catch (_) {}
      throw Exception(errorMsg);
    } catch (e) {
      ApiLogger.logError(
        title: title,
        url: endpoint,
        error: e,
      );
      rethrow;
    }
  }
}
