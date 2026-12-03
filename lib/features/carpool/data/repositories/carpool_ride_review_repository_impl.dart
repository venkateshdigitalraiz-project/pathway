import 'dart:convert';
import 'dart:io';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/storage/auth_local_storage.dart';
import '../../../../core/utils/api_logger.dart';
import '../../domain/entities/carpool_ride_review_entity.dart';
import '../../domain/repositories/carpool_ride_review_repository.dart';

class CarpoolRideReviewRepositoryImpl implements CarpoolRideReviewRepository {
  static final CarpoolRideReviewRepositoryImpl _instance =
      CarpoolRideReviewRepositoryImpl._internal();

  factory CarpoolRideReviewRepositoryImpl() => _instance;

  CarpoolRideReviewRepositoryImpl._internal();

  @override
  Future<void> submitReview(
    CarpoolRideReviewSubmissionEntity submission,
  ) async {
    final bookingId = submission.bookingId.trim();
    if (bookingId.isEmpty) {
      throw Exception('Booking ID is required to submit a review.');
    }

    final endpoint = ApiEndpoints.ratePassenger(bookingId);
    final uri = Uri.parse(endpoint);

    final comment = submission.comment.trim();
    final tagsText = submission.tags.join(', ');
    final reviewText = comment.isNotEmpty
        ? comment
        : (tagsText.isNotEmpty ? tagsText : 'Great ride experience.');

    final payload = jsonEncode({
      'score': submission.rating,
      'review': reviewText,
      'punctuality': submission.rating,
    });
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
        title: 'RATE_PASSENGER',
        url: endpoint,
        method: 'POST',
        body: payload,
        headers: headers,
      );

      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 10);

      final request = await client
          .postUrl(uri)
          .timeout(const Duration(seconds: 10));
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
        title: 'RATE_PASSENGER',
        url: endpoint,
        statusCode: response.statusCode,
        responseBody: body,
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return;
      }

      String errorMsg = 'Failed to submit review (${response.statusCode})';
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
        title: 'RATE_PASSENGER',
        url: endpoint,
        error: e,
      );
      rethrow;
    }
  }
}
