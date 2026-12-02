import '../entities/carpool_booking_chat_entity.dart';

abstract class CarpoolBookingChatRepository {
  Future<CarpoolBookingChatResponseEntity> getBookingChat({
    required String bookingId,
    int limit = 50,
    String? before,
  });

  Future<CarpoolBookingChatMessageEntity> sendBookingChatMessage({
    required String bookingId,
    required String message,
    String messageType = 'text',
  });

  Future<void> markBookingChatAsRead({required String bookingId});
}
