import '../repositories/my_ride_booking_repository.dart';

/// UseCase to rate a completed ride via `POST /api/carpool/rides/{id}/rate`.
class RateRideUseCase {
  final MyRideBookingRepository repository;

  const RateRideUseCase(this.repository);

  Future<String> call({
    required String rideId,
    required String bookingId,
    required int score,
    required String review,
  }) {
    if (rideId.trim().isEmpty) {
      throw Exception('Ride ID is required to submit a rating.');
    }
    if (bookingId.trim().isEmpty) {
      throw Exception('Booking ID is required to submit a rating.');
    }
    if (score < 1 || score > 5) {
      throw Exception('Please select a rating between 1 and 5.');
    }
    return repository.rateRide(
      rideId: rideId.trim(),
      bookingId: bookingId.trim(),
      score: score,
      review: review.trim(),
    );
  }
}
