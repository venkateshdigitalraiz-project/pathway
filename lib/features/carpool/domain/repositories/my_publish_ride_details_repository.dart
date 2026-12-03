import '../entities/my_publish_ride_details_entity.dart';

/// Contract for fetching publisher ride details and driver booking actions
abstract class MyPublishRideDetailsRepository {
  Future<MyPublishRideDetailsEntity> getPublishRideDetails(String rideId);

  Future<bool> verifyPickupOtp({
    required String bookingId,
    required String otp,
  });

  Future<String> startRide(String rideId);

  Future<String> completeRide(String rideId);
}
