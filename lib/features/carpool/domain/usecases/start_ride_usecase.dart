import '../repositories/my_publish_ride_details_repository.dart';

/// UseCase to start a published ride via `POST /api/carpool/rides/{id}/start`.
class StartRideUseCase {
  final MyPublishRideDetailsRepository repository;

  const StartRideUseCase(this.repository);

  Future<String> call(String rideId) {
    final trimmed = rideId.trim();
    if (trimmed.isEmpty) {
      throw Exception('Ride ID is required to start the ride.');
    }
    return repository.startRide(trimmed);
  }
}
