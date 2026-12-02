import 'dart:convert';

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
    final payload = jsonEncode({
      'rideId': submission.rideId,
      'bookingId': submission.bookingId,
      'rating': submission.rating,
      'comment': submission.comment,
      'tags': submission.tags,
    });

    ApiLogger.logRequest(
      title: 'SUBMIT_CARPOOL_RIDE_REVIEW',
      url: 'carpool/reviews',
      method: 'POST',
      body: payload,
    );

    await Future.delayed(const Duration(milliseconds: 450));

    ApiLogger.logResponse(
      title: 'SUBMIT_CARPOOL_RIDE_REVIEW',
      url: 'carpool/reviews',
      statusCode: 200,
      responseBody: '{"status":"success","message":"Review submitted"}',
    );
  }
}
