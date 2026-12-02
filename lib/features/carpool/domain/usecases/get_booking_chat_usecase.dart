import '../entities/carpool_booking_chat_entity.dart';
import '../repositories/carpool_booking_chat_repository.dart';

class GetBookingChatUseCase {
  final CarpoolBookingChatRepository repository;

  GetBookingChatUseCase(this.repository);

  Future<CarpoolBookingChatResponseEntity> call({
    required String bookingId,
    int limit = 50,
    String? before,
  }) {
    return repository.getBookingChat(
      bookingId: bookingId,
      limit: limit,
      before: before,
    );
  }
}

class MarkBookingChatReadUseCase {
  final CarpoolBookingChatRepository repository;

  MarkBookingChatReadUseCase(this.repository);

  Future<void> call({required String bookingId}) {
    return repository.markBookingChatAsRead(bookingId: bookingId);
  }
}
