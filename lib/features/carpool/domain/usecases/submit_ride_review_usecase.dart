import '../entities/carpool_ride_review_entity.dart';
import '../repositories/carpool_ride_review_repository.dart';

class SubmitRideReviewUseCase {
  final CarpoolRideReviewRepository repository;

  SubmitRideReviewUseCase(this.repository);

  Future<void> call(CarpoolRideReviewSubmissionEntity submission) {
    if (submission.rating < 1 || submission.rating > 5) {
      throw ArgumentError('Please select a rating between 1 and 5 stars.');
    }
    return repository.submitReview(submission);
  }
}
