import '../repositories/my_publish_ride_details_repository.dart';

/// UseCase to complete a published ride via `POST /api/carpool/rides/{id}/complete`.
class CompleteRideUseCase {
  final MyPublishRideDetailsRepository repository;

  const CompleteRideUseCase(this.repository);

  Future<String> call(String rideId) {
    final trimmed = rideId.trim();
    if (trimmed.isEmpty) {
      throw Exception('Ride ID is required to complete the ride.');
    }
    return repository.completeRide(trimmed);
  }
}
