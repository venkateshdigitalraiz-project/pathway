import 'dart:convert';

import 'package:intl/intl.dart';

import '../../../../core/storage/auth_local_storage.dart';
import '../../domain/entities/carpool_booking_chat_entity.dart';

class CarpoolBookingChatMessageModel extends CarpoolBookingChatMessageEntity {
  const CarpoolBookingChatMessageModel({
    required super.id,
    required super.bookingId,
    required super.senderId,
    super.senderName,
    super.senderRole,
    required super.message,
    super.messageType = 'text',
    super.createdAt,
    required super.formattedTime,
    required super.isMe,
    super.isRead = false,
    super.readAt,
  });

  /// Resolves the authenticated user's real ID from [AuthLocalStorage] or JWT token,
  /// ignoring synthetic `'usr_...'` fallback IDs.
  static String? resolveCurrentUserId(
    AuthLocalStorage storage,
    String token,
  ) {
    final userData = storage.getUserData();
    dynamic rawId = userData?['_id'] ?? userData?['id'] ?? userData?['userId'];
    if (rawId == null && userData?['user'] is Map) {
      final nested = userData!['user'] as Map;
      rawId = nested['_id'] ?? nested['id'] ?? nested['userId'];
    }
    String? candidate = rawId?.toString().trim();

    if (candidate == null || candidate.isEmpty) {
      final profileId = storage.getUserProfile()?.id.trim();
      if (profileId != null &&
          profileId.isNotEmpty &&
          !profileId.startsWith('usr_')) {
        candidate = profileId;
      }
    }

    if ((candidate == null || candidate.isEmpty) && token.contains('.')) {
      try {
        final parts = token.split('.');
        if (parts.length >= 2) {
          final normalized = base64Url.normalize(parts[1]);
          final decoded = jsonDecode(utf8.decode(base64Url.decode(normalized)));
          if (decoded is Map) {
            candidate = (decoded['id'] ??
                    decoded['_id'] ??
                    decoded['userId'] ??
                    decoded['sub'])
                ?.toString()
                .trim();
          }
        }
      } catch (_) {}
    }

    return (candidate != null && candidate.isNotEmpty) ? candidate : null;
  }

  static String _extractSenderId(Map<String, dynamic> json) {
    final rawSenderId = json['senderId'];
    if (rawSenderId is Map) {
      return (rawSenderId['_id'] ??
              rawSenderId['id'] ??
              rawSenderId['userId'] ??
              '')
          .toString()
          .trim();
    }
    if (rawSenderId != null && rawSenderId.toString().trim().isNotEmpty) {
      return rawSenderId.toString().trim();
    }

    final rawSender = json['sender'];
    if (rawSender is Map) {
      return (rawSender['_id'] ??
              rawSender['id'] ??
              rawSender['userId'] ??
              '')
          .toString()
          .trim();
    }
    if (rawSender != null && rawSender.toString().trim().isNotEmpty) {
      return rawSender.toString().trim();
    }

    return (json['userId'] ?? json['from'] ?? '').toString().trim();
  }

  factory CarpoolBookingChatMessageModel.fromJson(
    Map<String, dynamic> json, {
    String? currentUserId,
    String? fallbackBookingId,
  }) {
    final String resolvedSenderId = _extractSenderId(json);
    String? resolvedSenderName = json['senderName']?.toString();
    final rawSender = json['sender'];
    if (rawSender is Map) {
      resolvedSenderName ??=
          (rawSender['name'] ?? rawSender['fullName'])?.toString();
    } else if (json['senderId'] is Map) {
      final senderMap = json['senderId'] as Map;
      resolvedSenderName ??=
          (senderMap['name'] ?? senderMap['fullName'])?.toString();
    }

    final String? rawCreatedAt =
        (json['createdAt'] ?? json['timestamp'] ?? json['sentAt'])?.toString();
    final DateTime? parsedDate = rawCreatedAt != null
        ? DateTime.tryParse(rawCreatedAt)?.toLocal()
        : null;
    final String formattedTime = parsedDate != null
        ? DateFormat('h:mm a').format(parsedDate)
        : (json['time']?.toString() ?? 'Now');

    final String normalizedCurrentUserId = currentUserId?.trim() ?? '';
    final bool? explicitIsMe = json['isMe'] is bool
        ? json['isMe'] as bool
        : (json['isMine'] is bool ? json['isMine'] as bool : null);

    // Compare actual senderId against currentUserId whenever both are available
    final bool computedIsMe =
        (resolvedSenderId.isNotEmpty && normalizedCurrentUserId.isNotEmpty)
            ? resolvedSenderId.toLowerCase() ==
                normalizedCurrentUserId.toLowerCase()
            : (explicitIsMe ?? false);

    final String? rawReadAt =
        (json['readAt'] ?? json['seenAt'] ?? json['read_at'])?.toString();
    final DateTime? parsedReadAt =
        rawReadAt != null && rawReadAt.isNotEmpty
            ? DateTime.tryParse(rawReadAt)?.toLocal()
            : null;
    final dynamic rawIsRead = json['isRead'] ?? json['read'] ?? json['seen'];
    final bool? parsedIsRead = rawIsRead is bool
        ? rawIsRead
        : (rawIsRead is num
            ? rawIsRead != 0
            : (rawIsRead is String
                ? rawIsRead.toLowerCase() == 'true' || rawIsRead == '1'
                : null));
    final bool resolvedIsRead =
        (parsedIsRead == true) || (parsedReadAt != null);

    return CarpoolBookingChatMessageModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      bookingId: (json['bookingId'] ?? fallbackBookingId ?? '').toString(),
      senderId: resolvedSenderId,
      senderName: resolvedSenderName,
      senderRole: json['senderRole']?.toString(),
      message: (json['message'] ?? json['text'] ?? json['content'] ?? '')
          .toString(),
      messageType: json['messageType']?.toString() ?? 'text',
      createdAt: parsedDate,
      formattedTime: formattedTime,
      isMe: computedIsMe,
      isRead: resolvedIsRead,
      readAt: parsedReadAt,
    );
  }
}

class CarpoolBookingChatResponseModel extends CarpoolBookingChatResponseEntity {
  const CarpoolBookingChatResponseModel({
    required super.messages,
    super.hasMore = false,
    super.nextCursor,
  });

  factory CarpoolBookingChatResponseModel.fromJson(
    dynamic json, {
    String? currentUserId,
    String? bookingId,
  }) {
    List<dynamic> rawList = const [];
    bool hasMore = false;
    String? nextCursor;

    if (json is Map<String, dynamic>) {
      final dynamic data = json['data'];
      if (data is List) {
        rawList = data;
      } else if (data is Map<String, dynamic>) {
        if (data['messages'] is List) {
          rawList = data['messages'] as List;
        } else if (data['chat'] is List) {
          rawList = data['chat'] as List;
        } else if (data['items'] is List) {
          rawList = data['items'] as List;
        }
        hasMore = data['hasMore'] as bool? ?? false;
        nextCursor =
            (data['nextCursor'] ?? data['before'] ?? data['cursor'])?.toString();
      } else if (json['messages'] is List) {
        rawList = json['messages'] as List;
      }

      if (json['pagination'] is Map) {
        final pag = json['pagination'] as Map;
        hasMore = pag['hasMore'] as bool? ?? hasMore;
        nextCursor ??=
            (pag['nextCursor'] ?? pag['before'] ?? pag['cursor'])?.toString();
      }
      hasMore = json['hasMore'] as bool? ?? hasMore;
      nextCursor ??=
          (json['nextCursor'] ?? json['before'] ?? json['cursor'])?.toString();
    } else if (json is List) {
      rawList = json;
    }

    final parsedMessages = rawList
        .whereType<Map>()
        .map(
          (item) => CarpoolBookingChatMessageModel.fromJson(
            Map<String, dynamic>.from(item),
            currentUserId: currentUserId,
            fallbackBookingId: bookingId,
          ),
        )
        .toList();

    // Ensure chronological order (oldest -> newest) for chat list
    parsedMessages.sort((a, b) {
      if (a.createdAt == null || b.createdAt == null) return 0;
      return a.createdAt!.compareTo(b.createdAt!);
    });

    if (nextCursor == null &&
        hasMore &&
        parsedMessages.isNotEmpty &&
        parsedMessages.first.createdAt != null) {
      nextCursor = parsedMessages.first.createdAt!.toUtc().toIso8601String();
    }

    return CarpoolBookingChatResponseModel(
      messages: parsedMessages,
      hasMore: hasMore,
      nextCursor: nextCursor,
    );
  }
}
