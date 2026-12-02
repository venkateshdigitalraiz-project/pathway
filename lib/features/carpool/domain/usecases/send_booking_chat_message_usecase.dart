import '../entities/carpool_booking_chat_entity.dart';
import '../repositories/carpool_booking_chat_repository.dart';

class SendBookingChatMessageUseCase {
  final CarpoolBookingChatRepository repository;

  SendBookingChatMessageUseCase(this.repository);

  Future<CarpoolBookingChatMessageEntity> call({
    required String bookingId,
    required String message,
    String messageType = 'text',
  }) {
    final trimmed = message.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Message cannot be empty');
    }
    final safeMessage =
        trimmed.length > 2000 ? trimmed.substring(0, 2000) : trimmed;
    final safeType =
        (messageType == 'location' || messageType == 'text')
            ? messageType
            : 'text';

    return repository.sendBookingChatMessage(
      bookingId: bookingId,
      message: safeMessage,
      messageType: safeType,
    );
  }
}
