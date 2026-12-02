import '../repositories/my_publish_ride_details_repository.dart';

/// UseCase to verify a passenger's 4-digit pickup OTP at boarding
class VerifyPickupOtpUseCase {
  final MyPublishRideDetailsRepository repository;

  const VerifyPickupOtpUseCase(this.repository);

  Future<bool> call({
    required String bookingId,
    required String otp,
  }) {
    final trimmed = otp.trim();
    if (trimmed.length != 4 || int.tryParse(trimmed) == null) {
      throw Exception('Please enter a valid 4-digit OTP');
    }
    return repository.verifyPickupOtp(bookingId: bookingId, otp: trimmed);
  }
}
