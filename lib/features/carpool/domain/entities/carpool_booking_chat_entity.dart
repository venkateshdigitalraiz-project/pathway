import 'package:equatable/equatable.dart';

/// Single chat message item returned by GET /api/carpool/bookings/:id/chat
class CarpoolBookingChatMessageEntity extends Equatable {
  final String id;
  final String bookingId;
  final String senderId;
  final String? senderName;
  final String? senderRole;
  final String message;
  final String messageType;
  final DateTime? createdAt;
  final String formattedTime;
  final bool isMe;
  final bool isRead;
  final DateTime? readAt;

  const CarpoolBookingChatMessageEntity({
    required this.id,
    required this.bookingId,
    required this.senderId,
    this.senderName,
    this.senderRole,
    required this.message,
    this.messageType = 'text',
    this.createdAt,
    required this.formattedTime,
    required this.isMe,
    this.isRead = false,
    this.readAt,
  });

  CarpoolBookingChatMessageEntity copyWith({
    String? id,
    String? bookingId,
    String? senderId,
    String? senderName,
    String? senderRole,
    String? message,
    String? messageType,
    DateTime? createdAt,
    String? formattedTime,
    bool? isMe,
    bool? isRead,
    DateTime? readAt,
  }) {
    return CarpoolBookingChatMessageEntity(
      id: id ?? this.id,
      bookingId: bookingId ?? this.bookingId,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      senderRole: senderRole ?? this.senderRole,
      message: message ?? this.message,
      messageType: messageType ?? this.messageType,
      createdAt: createdAt ?? this.createdAt,
      formattedTime: formattedTime ?? this.formattedTime,
      isMe: isMe ?? this.isMe,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        bookingId,
        senderId,
        senderName,
        senderRole,
        message,
        messageType,
        createdAt,
        formattedTime,
        isMe,
        isRead,
        readAt,
      ];
}

/// Paginated response wrapper for booking chat messages
class CarpoolBookingChatResponseEntity extends Equatable {
  final List<CarpoolBookingChatMessageEntity> messages;
  final bool hasMore;
  final String? nextCursor;

  const CarpoolBookingChatResponseEntity({
    required this.messages,
    this.hasMore = false,
    this.nextCursor,
  });

  @override
  List<Object?> get props => [messages, hasMore, nextCursor];
}
