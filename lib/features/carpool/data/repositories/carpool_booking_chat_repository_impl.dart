import 'dart:convert';
import 'dart:io';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/storage/auth_local_storage.dart';
import '../../../../core/utils/api_logger.dart';
import '../../domain/entities/carpool_booking_chat_entity.dart';
import '../../domain/repositories/carpool_booking_chat_repository.dart';
import '../models/carpool_booking_chat_model.dart';

class CarpoolBookingChatRepositoryImpl
    implements CarpoolBookingChatRepository {
  static final CarpoolBookingChatRepositoryImpl _instance =
      CarpoolBookingChatRepositoryImpl._internal();

  factory CarpoolBookingChatRepositoryImpl() => _instance;

  CarpoolBookingChatRepositoryImpl._internal();

  @override
  Future<CarpoolBookingChatResponseEntity> getBookingChat({
    required String bookingId,
    int limit = 50,
    String? before,
  }) async {
    final clampedLimit = limit.clamp(1, 200);
    final queryParams = <String, String>{
      'limit': '$clampedLimit',
      if (before != null && before.trim().isNotEmpty) 'before': before.trim(),
    };

    final baseUri = Uri.parse(ApiEndpoints.bookingChat(bookingId));
    final uri = baseUri.replace(queryParameters: queryParams);

    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 10);

    try {
      final storage = AuthLocalStorage();
      await storage.init();
      final token =
          await storage.getAccessTokenAsync() ?? storage.getToken() ?? '';
      final String? currentUserId =
          CarpoolBookingChatMessageModel.resolveCurrentUserId(storage, token);

      if (token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      ApiLogger.logRequest(
        title: 'GET_BOOKING_CHAT',
        url: uri.toString(),
        method: 'GET',
        body: '',
        headers: headers,
      );

      final request =
          await client.getUrl(uri).timeout(const Duration(seconds: 10));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      if (token.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }

      final response =
          await request.close().timeout(const Duration(seconds: 10));
      final body = await response.transform(utf8.decoder).join();

      ApiLogger.logResponse(
        title: 'GET_BOOKING_CHAT',
        url: uri.toString(),
        statusCode: response.statusCode,
        responseBody: body,
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(body);
        return CarpoolBookingChatResponseModel.fromJson(
          decoded,
          currentUserId: currentUserId,
          bookingId: bookingId,
        );
      } else {
        String errorMsg = 'Failed to load booking chat (${response.statusCode})';
        try {
          final decoded = jsonDecode(body);
          if (decoded is Map && decoded['message'] != null) {
            errorMsg = decoded['message'].toString();
          }
        } catch (_) {}
        throw Exception(errorMsg);
      }
    } catch (e) {
      ApiLogger.logError(
        title: 'GET_BOOKING_CHAT',
        url: uri.toString(),
        error: e,
      );
      rethrow;
    } finally {
      client.close();
    }
  }

  @override
  Future<CarpoolBookingChatMessageEntity> sendBookingChatMessage({
    required String bookingId,
    required String message,
    String messageType = 'text',
  }) async {
    final endpoint = ApiEndpoints.bookingChat(bookingId);
    final uri = Uri.parse(endpoint);

    final payload = jsonEncode({
      'message': message,
      'messageType': messageType,
    });

    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 10);

    try {
      final storage = AuthLocalStorage();
      await storage.init();
      final token =
          await storage.getAccessTokenAsync() ?? storage.getToken() ?? '';
      final String? currentUserId =
          CarpoolBookingChatMessageModel.resolveCurrentUserId(storage, token);

      if (token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      ApiLogger.logRequest(
        title: 'POST_BOOKING_CHAT',
        url: uri.toString(),
        method: 'POST',
        body: payload,
        headers: headers,
      );

      final request =
          await client.postUrl(uri).timeout(const Duration(seconds: 10));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      if (token.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      request.add(utf8.encode(payload));

      final response =
          await request.close().timeout(const Duration(seconds: 10));
      final body = await response.transform(utf8.decoder).join();

      ApiLogger.logResponse(
        title: 'POST_BOOKING_CHAT',
        url: uri.toString(),
        statusCode: response.statusCode,
        responseBody: body,
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(body);
        Map<String, dynamic>? msgMap;

        if (decoded is Map<String, dynamic>) {
          if (decoded['data'] is Map<String, dynamic>) {
            final data = decoded['data'] as Map<String, dynamic>;
            if (data['message'] is Map<String, dynamic>) {
              msgMap = data['message'] as Map<String, dynamic>;
            } else if (data['chat'] is Map<String, dynamic>) {
              msgMap = data['chat'] as Map<String, dynamic>;
            } else if (data.containsKey('_id') ||
                data.containsKey('id') ||
                data['message'] is String) {
              msgMap = data;
            }
          } else if (decoded['message'] is Map<String, dynamic>) {
            msgMap = decoded['message'] as Map<String, dynamic>;
          } else if (decoded.containsKey('_id') || decoded.containsKey('id')) {
            msgMap = decoded;
          }
        }

        if (msgMap != null) {
          final parsed = CarpoolBookingChatMessageModel.fromJson(
            msgMap,
            currentUserId: currentUserId ?? 'me',
            fallbackBookingId: bookingId,
          );
          return CarpoolBookingChatMessageEntity(
            id: parsed.id.isNotEmpty
                ? parsed.id
                : 'sent_${DateTime.now().millisecondsSinceEpoch}',
            bookingId: parsed.bookingId,
            senderId: parsed.senderId,
            senderName: parsed.senderName,
            senderRole: parsed.senderRole,
            message: parsed.message.isNotEmpty ? parsed.message : message,
            messageType: parsed.messageType,
            createdAt: parsed.createdAt ?? DateTime.now(),
            formattedTime: parsed.formattedTime,
            isMe: true,
            isRead: false,
            readAt: null,
          );
        }

        final now = DateTime.now();
        return CarpoolBookingChatMessageEntity(
          id: 'sent_${now.millisecondsSinceEpoch}',
          bookingId: bookingId,
          senderId: currentUserId ?? 'me',
          message: message,
          messageType: messageType,
          createdAt: now,
          formattedTime:
              '${now.hour % 12 == 0 ? 12 : now.hour % 12}:${now.minute.toString().padLeft(2, '0')} ${now.hour >= 12 ? 'PM' : 'AM'}',
          isMe: true,
          isRead: false,
        );
      } else {
        String errorMsg = 'Failed to send message (${response.statusCode})';
        try {
          final decoded = jsonDecode(body);
          if (decoded is Map && decoded['message'] != null) {
            errorMsg = decoded['message'].toString();
          }
        } catch (_) {}
        throw Exception(errorMsg);
      }
    } catch (e) {
      ApiLogger.logError(
        title: 'POST_BOOKING_CHAT',
        url: uri.toString(),
        error: e,
      );
      rethrow;
    } finally {
      client.close();
    }
  }

  @override
  Future<void> markBookingChatAsRead({required String bookingId}) async {
    final endpoint = ApiEndpoints.markBookingChatRead(bookingId);
    final uri = Uri.parse(endpoint);

    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 10);

    try {
      final storage = AuthLocalStorage();
      await storage.init();
      final token =
          await storage.getAccessTokenAsync() ?? storage.getToken() ?? '';

      if (token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      ApiLogger.logRequest(
        title: 'PATCH_BOOKING_CHAT_READ',
        url: uri.toString(),
        method: 'PATCH',
        body: '',
        headers: headers,
      );

      final request =
          await client.patchUrl(uri).timeout(const Duration(seconds: 10));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      if (token.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }

      final response =
          await request.close().timeout(const Duration(seconds: 10));
      final body = await response.transform(utf8.decoder).join();

      ApiLogger.logResponse(
        title: 'PATCH_BOOKING_CHAT_READ',
        url: uri.toString(),
        statusCode: response.statusCode,
        responseBody: body,
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        String errorMsg =
            'Failed to mark chat as read (${response.statusCode})';
        try {
          final decoded = jsonDecode(body);
          if (decoded is Map && decoded['message'] != null) {
            errorMsg = decoded['message'].toString();
          }
        } catch (_) {}
        throw Exception(errorMsg);
      }
    } catch (e) {
      ApiLogger.logError(
        title: 'PATCH_BOOKING_CHAT_READ',
        url: uri.toString(),
        error: e,
      );
      rethrow;
    } finally {
      client.close();
    }
  }
}
