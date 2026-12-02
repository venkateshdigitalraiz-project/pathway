import '../entities/carpool_ride_review_entity.dart';

abstract class CarpoolRideReviewRepository {
  Future<void> submitReview(CarpoolRideReviewSubmissionEntity submission);
}
