import '../entities/rider_booking_entity.dart';

abstract class MyRideBookingRepository {
  Future<List<RiderBookingEntity>> getMyRideBookings();
  Future<String?> cancelBooking(String bookingId, {String? reason});
  Future<String> rateRide({
    required String rideId,
    required String bookingId,
    required int score,
    required String review,
  });
}
