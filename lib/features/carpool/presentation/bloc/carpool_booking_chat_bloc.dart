import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/socket/socket.dart';
import '../../../../core/storage/auth_local_storage.dart';
import '../../data/models/carpool_booking_chat_model.dart';
import '../../domain/entities/carpool_booking_chat_entity.dart';
import '../../domain/usecases/get_booking_chat_usecase.dart';
import '../../domain/usecases/send_booking_chat_message_usecase.dart';

// ── EVENTS ───────────────────────────────────────────────────────────────────

abstract class CarpoolBookingChatEvent extends Equatable {
  const CarpoolBookingChatEvent();

  @override
  List<Object?> get props => [];
}

class CarpoolBookingChatStarted extends CarpoolBookingChatEvent {
  final String bookingId;
  final int limit;

  const CarpoolBookingChatStarted({required this.bookingId, this.limit = 50});

  @override
  List<Object?> get props => [bookingId, limit];
}

class CarpoolBookingChatLoadOlderRequested extends CarpoolBookingChatEvent {
  final String bookingId;
  final int limit;

  const CarpoolBookingChatLoadOlderRequested({
    required this.bookingId,
    this.limit = 50,
  });

  @override
  List<Object?> get props => [bookingId, limit];
}

class CarpoolBookingChatLocalMessageAdded extends CarpoolBookingChatEvent {
  final String bookingId;
  final String text;

  const CarpoolBookingChatLocalMessageAdded({
    required this.bookingId,
    required this.text,
  });

  @override
  List<Object?> get props => [bookingId, text];
}

class CarpoolBookingChatSendMessageRequested extends CarpoolBookingChatEvent {
  final String bookingId;
  final String message;
  final String messageType;

  const CarpoolBookingChatSendMessageRequested({
    required this.bookingId,
    required this.message,
    this.messageType = 'text',
  });

  @override
  List<Object?> get props => [bookingId, message, messageType];
}

class CarpoolBookingChatTypingChanged extends CarpoolBookingChatEvent {
  final bool isTyping;

  const CarpoolBookingChatTypingChanged(this.isTyping);

  @override
  List<Object?> get props => [isTyping];
}

class CarpoolBookingChatMarkReadRequested extends CarpoolBookingChatEvent {
  final String bookingId;

  const CarpoolBookingChatMarkReadRequested(this.bookingId);

  @override
  List<Object?> get props => [bookingId];
}

class _CarpoolBookingChatSocketReceived extends CarpoolBookingChatEvent {
  final String eventName;
  final dynamic data;

  const _CarpoolBookingChatSocketReceived(this.eventName, this.data);

  @override
  List<Object?> get props => [eventName, data];
}

// ── STATES ───────────────────────────────────────────────────────────────────

abstract class CarpoolBookingChatState extends Equatable {
  const CarpoolBookingChatState();

  @override
  List<Object?> get props => [];
}

class CarpoolBookingChatInitial extends CarpoolBookingChatState {
  const CarpoolBookingChatInitial();
}

class CarpoolBookingChatLoading extends CarpoolBookingChatState {
  const CarpoolBookingChatLoading();
}

class CarpoolBookingChatLoaded extends CarpoolBookingChatState {
  final List<CarpoolBookingChatMessageEntity> messages;
  final bool hasMore;
  final String? nextCursor;
  final bool isLoadingMore;
  final bool isSending;
  final String? sendError;
  final bool isRemoteTyping;
  final String? remoteTypingName;

  const CarpoolBookingChatLoaded({
    required this.messages,
    this.hasMore = false,
    this.nextCursor,
    this.isLoadingMore = false,
    this.isSending = false,
    this.sendError,
    this.isRemoteTyping = false,
    this.remoteTypingName,
  });

  CarpoolBookingChatLoaded copyWith({
    List<CarpoolBookingChatMessageEntity>? messages,
    bool? hasMore,
    String? nextCursor,
    bool? isLoadingMore,
    bool? isSending,
    String? sendError,
    bool clearSendError = false,
    bool? isRemoteTyping,
    String? remoteTypingName,
  }) {
    return CarpoolBookingChatLoaded(
      messages: messages ?? this.messages,
      hasMore: hasMore ?? this.hasMore,
      nextCursor: nextCursor ?? this.nextCursor,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isSending: isSending ?? this.isSending,
      sendError: clearSendError ? null : (sendError ?? this.sendError),
      isRemoteTyping: isRemoteTyping ?? this.isRemoteTyping,
      remoteTypingName: remoteTypingName ?? this.remoteTypingName,
    );
  }

  @override
  List<Object?> get props => [
    messages,
    hasMore,
    nextCursor,
    isLoadingMore,
    isSending,
    sendError,
    isRemoteTyping,
    remoteTypingName,
  ];
}

class CarpoolBookingChatFailure extends CarpoolBookingChatState {
  final String error;

  const CarpoolBookingChatFailure(this.error);

  @override
  List<Object?> get props => [error];
}

// ── BLOC ─────────────────────────────────────────────────────────────────────

class CarpoolBookingChatBloc
    extends Bloc<CarpoolBookingChatEvent, CarpoolBookingChatState> {
  final GetBookingChatUseCase getBookingChat;
  final SendBookingChatMessageUseCase sendBookingChatMessage;
  final MarkBookingChatReadUseCase markBookingChatRead;
  final SocketService _socketService = SocketService();

  StreamSubscription<Map<String, dynamic>>? _socketSub;
  StreamSubscription<void>? _reconnectSub;
  String? _activeBookingId;
  String? _currentUserId;
  bool _isTyping = false;
  bool _isMarkingRead = false;
  bool _pendingMarkRead = false;

  CarpoolBookingChatBloc({
    required this.getBookingChat,
    SendBookingChatMessageUseCase? sendBookingChatMessage,
    MarkBookingChatReadUseCase? markBookingChatRead,
  }) : sendBookingChatMessage =
           sendBookingChatMessage ??
           SendBookingChatMessageUseCase(getBookingChat.repository),
       markBookingChatRead =
           markBookingChatRead ??
           MarkBookingChatReadUseCase(getBookingChat.repository),
       super(const CarpoolBookingChatInitial()) {
    on<CarpoolBookingChatStarted>(_onStarted);
    on<CarpoolBookingChatLoadOlderRequested>(_onLoadOlder);
    on<CarpoolBookingChatLocalMessageAdded>(_onLocalMessageAdded);
    on<CarpoolBookingChatSendMessageRequested>(_onSendMessage);
    on<CarpoolBookingChatTypingChanged>(_onTypingChanged);
    on<CarpoolBookingChatMarkReadRequested>(_onMarkReadRequested);
    on<_CarpoolBookingChatSocketReceived>(_onSocketEvent);
  }

  Future<void> _resolveCurrentUserId() async {
    if (_currentUserId != null && _currentUserId!.isNotEmpty) return;
    final storage = AuthLocalStorage();
    await storage.init();
    final token =
        await storage.getAccessTokenAsync() ?? storage.getToken() ?? '';
    _currentUserId = CarpoolBookingChatMessageModel.resolveCurrentUserId(
      storage,
      token,
    );
  }

  void _subscribeToSocket(String bookingId) {
    _socketSub?.cancel();
    _reconnectSub?.cancel();

    _socketSub = _socketService.onAnyEvent.listen((eventMap) {
      final eventName = eventMap['event']?.toString() ?? '';
      if (eventName == SocketService.eventBookingChatJoined ||
          eventName == SocketService.eventBookingNewMessage ||
          eventName == SocketService.eventBookingMessagesRead ||
          eventName == SocketService.eventBookingTyping ||
          eventName == SocketService.eventCarpoolChatMessage ||
          eventName == SocketService.eventBookingChatError) {
        add(_CarpoolBookingChatSocketReceived(eventName, eventMap['data']));
      }
    });

    _reconnectSub = _socketService.onConnected.listen((_) {
      if (_activeBookingId != null && _activeBookingId!.isNotEmpty) {
        _socketService.joinBookingChat(_activeBookingId!);
      }
    });
  }

  Future<void> _onStarted(
    CarpoolBookingChatStarted event,
    Emitter<CarpoolBookingChatState> emit,
  ) async {
    _activeBookingId = event.bookingId;
    await _resolveCurrentUserId();
    _subscribeToSocket(event.bookingId);

    // Connect / ensure shared Socket.IO connection and join booking chat room
    _socketService.ensureConnected().then((connected) {
      if (connected && _activeBookingId == event.bookingId) {
        _socketService.joinBookingChat(event.bookingId);
      }
    });

    emit(const CarpoolBookingChatLoading());
    try {
      final result = await getBookingChat(
        bookingId: event.bookingId,
        limit: event.limit,
      );
      emit(
        CarpoolBookingChatLoaded(
          messages: result.messages,
          hasMore: result.hasMore,
          nextCursor: result.nextCursor,
        ),
      );

      // Only call PATCH mark-read when there are unread incoming messages
      // from the other participant; never mark outgoing messages as read on open.
      final hasUnreadIncoming = result.messages.any(
        (m) => !m.isMe && !m.isRead,
      );
      if (hasUnreadIncoming) {
        add(CarpoolBookingChatMarkReadRequested(event.bookingId));
      }
    } catch (e) {
      emit(
        CarpoolBookingChatFailure(e.toString().replaceFirst('Exception: ', '')),
      );
    }
  }

  Future<void> _onLoadOlder(
    CarpoolBookingChatLoadOlderRequested event,
    Emitter<CarpoolBookingChatState> emit,
  ) async {
    final current = state;
    if (current is! CarpoolBookingChatLoaded ||
        current.isLoadingMore ||
        !current.hasMore ||
        current.nextCursor == null) {
      return;
    }

    emit(current.copyWith(isLoadingMore: true));
    try {
      final older = await getBookingChat(
        bookingId: event.bookingId,
        limit: event.limit,
        before: current.nextCursor,
      );
      final existingIds = current.messages.map((m) => m.id).toSet();
      final uniqueOlder = older.messages
          .where((m) => !existingIds.contains(m.id))
          .toList();

      emit(
        CarpoolBookingChatLoaded(
          messages: [...uniqueOlder, ...current.messages],
          hasMore: older.hasMore,
          nextCursor: older.nextCursor,
          isLoadingMore: false,
          isRemoteTyping: current.isRemoteTyping,
          remoteTypingName: current.remoteTypingName,
        ),
      );
    } catch (_) {
      emit(current.copyWith(isLoadingMore: false));
    }
  }

  void _onLocalMessageAdded(
    CarpoolBookingChatLocalMessageAdded event,
    Emitter<CarpoolBookingChatState> emit,
  ) {
    final trimmed = event.text.trim();
    if (trimmed.isEmpty) return;

    final now = DateTime.now();
    final newItem = CarpoolBookingChatMessageEntity(
      id: 'local_${now.millisecondsSinceEpoch}',
      bookingId: event.bookingId,
      senderId: _currentUserId ?? 'me',
      message: trimmed,
      createdAt: now,
      formattedTime: DateFormat('h:mm a').format(now),
      isMe: true,
      isRead: true,
    );

    final current = state;
    if (current is CarpoolBookingChatLoaded) {
      emit(current.copyWith(messages: [...current.messages, newItem]));
    } else {
      emit(CarpoolBookingChatLoaded(messages: [newItem]));
    }
  }

  /// Sends a message using REST POST (`sendBookingChatMessage`) only,
  /// deduplicating against any concurrent `carpool:new_message` Socket.IO event
  /// and keeping `isRead: false` (grey double ticks) until recipient reads it.
  Future<void> _onSendMessage(
    CarpoolBookingChatSendMessageRequested event,
    Emitter<CarpoolBookingChatState> emit,
  ) async {
    final trimmed = event.message.trim();
    if (trimmed.isEmpty) return;

    final now = DateTime.now();
    final tempId = 'temp_${now.millisecondsSinceEpoch}';
    final optimisticItem = CarpoolBookingChatMessageEntity(
      id: tempId,
      bookingId: event.bookingId,
      senderId: _currentUserId ?? 'me',
      message: trimmed,
      messageType: event.messageType,
      createdAt: now,
      formattedTime: DateFormat('h:mm a').format(now),
      isMe: true,
      isRead: false,
    );

    final baseLoaded = state is CarpoolBookingChatLoaded
        ? (state as CarpoolBookingChatLoaded)
        : const CarpoolBookingChatLoaded(messages: []);

    emit(
      baseLoaded.copyWith(
        messages: [...baseLoaded.messages, optimisticItem],
        isSending: true,
        clearSendError: true,
      ),
    );

    // Clear typing indicator when sending
    if (_isTyping) {
      _isTyping = false;
      _socketService.emitBookingChatTyping(
        bookingId: event.bookingId,
        isTyping: false,
      );
    }

    try {
      final sentEntity = await sendBookingChatMessage(
        bookingId: event.bookingId,
        message: trimmed,
        messageType: event.messageType,
      );

      final latest = state;
      if (latest is CarpoolBookingChatLoaded) {
        final existingByIdIndex = sentEntity.id.isNotEmpty
            ? latest.messages.indexWhere((m) => m.id == sentEntity.id)
            : -1;

        List<CarpoolBookingChatMessageEntity> updatedList;
        if (existingByIdIndex != -1) {
          // Socket.IO `carpool:new_message` already delivered this message;
          // remove the temporary item and update the existing one in place.
          final existing = latest.messages[existingByIdIndex];
          updatedList = latest.messages
              .where((m) => m.id != tempId)
              .map(
                (m) => m.id == sentEntity.id
                    ? sentEntity.copyWith(
                        isRead: existing.isRead,
                        readAt: existing.readAt,
                      )
                    : m,
              )
              .toList();
        } else {
          updatedList = latest.messages
              .map(
                (m) => m.id == tempId
                    ? sentEntity.copyWith(isRead: false, readAt: null)
                    : m,
              )
              .toList();
        }

        updatedList = _sortChronologically(updatedList);
        emit(
          latest.copyWith(
            messages: updatedList,
            isSending: false,
            clearSendError: true,
          ),
        );
      }
    } catch (e) {
      final latest = state;
      if (latest is CarpoolBookingChatLoaded) {
        final revertedList = latest.messages
            .where((m) => m.id != tempId)
            .toList();
        emit(
          latest.copyWith(
            messages: revertedList,
            isSending: false,
            sendError: e.toString().replaceFirst('Exception: ', ''),
          ),
        );
      }
    }
  }

  List<CarpoolBookingChatMessageEntity> _sortChronologically(
    List<CarpoolBookingChatMessageEntity> list,
  ) {
    final sorted = [...list];
    sorted.sort((a, b) {
      if (a.createdAt == null || b.createdAt == null) return 0;
      return a.createdAt!.compareTo(b.createdAt!);
    });
    return sorted;
  }

  void _onTypingChanged(
    CarpoolBookingChatTypingChanged event,
    Emitter<CarpoolBookingChatState> emit,
  ) {
    if (_activeBookingId == null || _activeBookingId!.isEmpty) return;
    if (_isTyping == event.isTyping) return;
    _isTyping = event.isTyping;

    _socketService.emitBookingChatTyping(
      bookingId: _activeBookingId!,
      isTyping: event.isTyping,
    );
  }

  Future<void> _onMarkReadRequested(
    CarpoolBookingChatMarkReadRequested event,
    Emitter<CarpoolBookingChatState> emit,
  ) async {
    if (_isMarkingRead) {
      _pendingMarkRead = true;
      return;
    }
    _isMarkingRead = true;
    _pendingMarkRead = false;
    try {
      await markBookingChatRead(bookingId: event.bookingId);
      final current = state;
      if (current is CarpoolBookingChatLoaded) {
        final now = DateTime.now();
        final updated = current.messages
            .map(
              (m) => (!m.isMe && !m.isRead)
                  ? m.copyWith(isRead: true, readAt: m.readAt ?? now)
                  : m,
            )
            .toList();
        emit(current.copyWith(messages: updated));
      }
    } catch (_) {
      // Non-fatal: keep chat usable even if mark-read fails transiently
    } finally {
      _isMarkingRead = false;
      if (_pendingMarkRead &&
          !isClosed &&
          _activeBookingId != null &&
          _activeBookingId!.isNotEmpty) {
        _pendingMarkRead = false;
        add(CarpoolBookingChatMarkReadRequested(_activeBookingId!));
      }
    }
  }

  void _onSocketEvent(
    _CarpoolBookingChatSocketReceived event,
    Emitter<CarpoolBookingChatState> emit,
  ) {
    final current = state;
    final loaded = current is CarpoolBookingChatLoaded
        ? current
        : const CarpoolBookingChatLoaded(messages: []);

    final Map<String, dynamic> rawPayload = event.data is Map
        ? Map<String, dynamic>.from(event.data as Map)
        : const {};
    final Map<String, dynamic> payload =
        rawPayload['data'] is Map && !rawPayload.containsKey('bookingId')
        ? Map<String, dynamic>.from(rawPayload['data'] as Map)
        : rawPayload;

    final String? payloadBookingId =
        (payload['bookingId'] ?? payload['booking']?['_id'])?.toString();
    if (payloadBookingId != null &&
        payloadBookingId.isNotEmpty &&
        _activeBookingId != null &&
        payloadBookingId != _activeBookingId) {
      return;
    }

    switch (event.eventName) {
      case 'carpool:booking_chat_joined':
        // Successfully joined booking chat room
        break;

      case 'carpool:new_message':
      case 'CARPOOL_CHAT_MESSAGE':
        final rawMsg = payload['message'] is Map
            ? Map<String, dynamic>.from(payload['message'] as Map)
            : (payload['data'] is Map
                  ? Map<String, dynamic>.from(payload['data'] as Map)
                  : payload);

        final incoming = CarpoolBookingChatMessageModel.fromJson(
          rawMsg,
          currentUserId: _currentUserId,
          fallbackBookingId: _activeBookingId,
        );

        if (incoming.message.isEmpty && incoming.id.isEmpty) return;

        // Check if message with same ID already exists -> update instead of duplicate
        final existingByIdIndex = incoming.id.isNotEmpty
            ? loaded.messages.indexWhere((m) => m.id == incoming.id)
            : -1;

        List<CarpoolBookingChatMessageEntity> updated;
        if (existingByIdIndex != -1) {
          final existing = loaded.messages[existingByIdIndex];
          updated = [...loaded.messages];
          updated[existingByIdIndex] = incoming.copyWith(
            isRead: existing.isRead,
            readAt: existing.readAt,
          );
        } else {
          // Never mark outgoing messages read from carpool:new_message
          final sanitizedIncoming = incoming.isMe
              ? incoming.copyWith(isRead: false, readAt: null)
              : incoming;

          // Replace matching optimistic temp_ message if this is our own echo
          final tempIndex = sanitizedIncoming.isMe
              ? loaded.messages.indexWhere(
                  (m) =>
                      m.id.startsWith('temp_') &&
                      m.message.trim() == sanitizedIncoming.message.trim(),
                )
              : -1;

          if (tempIndex != -1) {
            updated = [...loaded.messages];
            updated[tempIndex] = sanitizedIncoming;
          } else {
            updated = [...loaded.messages, sanitizedIncoming];
          }
        }

        updated = _sortChronologically(updated);

        emit(
          loaded.copyWith(
            messages: updated,
            isRemoteTyping: incoming.isMe ? loaded.isRemoteTyping : false,
            clearSendError: true,
          ),
        );

        // If the incoming message is from the other participant while chat is open,
        // call PATCH /api/carpool/bookings/:id/chat/read so the sender gets blue ticks.
        if (!incoming.isMe &&
            !incoming.isRead &&
            _activeBookingId != null &&
            _activeBookingId!.isNotEmpty) {
          add(CarpoolBookingChatMarkReadRequested(_activeBookingId!));
        }
        break;

      case 'carpool:messages_read':
        final dynamic rawReader =
            payload['readBy'] ??
            payload['readerId'] ??
            payload['readByUserId'] ??
            payload['userId'] ??
            payload['participantId'] ??
            payload['senderId'];
        final String? readerId = rawReader is Map
            ? (rawReader['_id'] ?? rawReader['id'] ?? rawReader['userId'])
                  ?.toString()
            : rawReader?.toString();

        // Update only outgoing messages when the OTHER participant reads them
        if (readerId == null ||
            readerId.isEmpty ||
            _currentUserId == null ||
            _currentUserId!.isEmpty ||
            readerId == _currentUserId) {
          return;
        }

        final String? rawReadAt = payload['readAt']?.toString();
        final DateTime parsedReadAt =
            (rawReadAt != null && rawReadAt.isNotEmpty
                ? DateTime.tryParse(rawReadAt)?.toLocal()
                : null) ??
            DateTime.now();

        final Set<String>? readIds = payload['messageIds'] is List
            ? (payload['messageIds'] as List).map((e) => e.toString()).toSet()
            : null;

        final updated = loaded.messages.map((m) {
          if (!m.isMe) return m;
          if (readIds != null &&
              readIds.isNotEmpty &&
              !readIds.contains(m.id)) {
            return m;
          }
          return m.copyWith(isRead: true, readAt: m.readAt ?? parsedReadAt);
        }).toList();
        emit(loaded.copyWith(messages: updated));
        break;

      case 'carpool:typing':
        final typerId = (payload['userId'] ?? payload['senderId'])?.toString();
        if (typerId != null &&
            typerId.isNotEmpty &&
            typerId == _currentUserId) {
          return;
        }
        final bool typing =
            payload['isTyping'] == true || payload['typing'] == true;
        final String? typerName = (payload['userName'] ?? payload['senderName'])
            ?.toString();
        emit(
          loaded.copyWith(isRemoteTyping: typing, remoteTypingName: typerName),
        );
        break;

      case 'carpool:chat_error':
        final errMsg =
            (payload['message'] ?? payload['error'] ?? 'Chat socket error')
                .toString();
        emit(loaded.copyWith(sendError: errMsg, isSending: false));
        break;
    }
  }

  @override
  Future<void> close() {
    if (_activeBookingId != null && _activeBookingId!.isNotEmpty) {
      if (_isTyping) {
        _socketService.emitBookingChatTyping(
          bookingId: _activeBookingId!,
          isTyping: false,
        );
      }
      _socketService.leaveBookingChat(_activeBookingId!);
    }
    _socketSub?.cancel();
    _reconnectSub?.cancel();
    // Never disconnect the shared SocketService here.
    return super.close();
  }
}
