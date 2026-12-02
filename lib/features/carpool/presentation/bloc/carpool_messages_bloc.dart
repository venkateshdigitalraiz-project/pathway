import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pathway/core/utils/carpool_status.dart';

import '../../domain/entities/carpool_entities.dart';
import '../../domain/usecases/carpool_usecase.dart';
import '../../domain/usecases/carpool_usecases.dart';

abstract class CarpoolMessagesEvent extends Equatable {
  const CarpoolMessagesEvent();
  @override
  List<Object?> get props => [];
}

class CarpoolMessagesStarted extends CarpoolMessagesEvent {
  const CarpoolMessagesStarted();
}

class CarpoolMessagesTabChanged extends CarpoolMessagesEvent {
  const CarpoolMessagesTabChanged(this.index);
  final int index;
  @override
  List<Object?> get props => [index];
}

class CarpoolMessagesSearchChanged extends CarpoolMessagesEvent {
  const CarpoolMessagesSearchChanged(this.query);
  final String query;
  @override
  List<Object?> get props => [query];
}

class CarpoolMessageMarkedRead extends CarpoolMessagesEvent {
  const CarpoolMessageMarkedRead(this.messageId);
  final String messageId;
  @override
  List<Object?> get props => [messageId];
}

class CarpoolChatMessageSent extends CarpoolMessagesEvent {
  const CarpoolChatMessageSent({
    required this.messageId,
    required this.text,
    this.fallbackMessage,
  });

  final String messageId;
  final String text;
  final CarpoolMessageEntity? fallbackMessage;

  @override
  List<Object?> get props => [messageId, text, fallbackMessage];
}

class CarpoolMessagesState extends Equatable {
  const CarpoolMessagesState({
    this.status = CarpoolStatus.initial,
    this.tabIndex = 0,
    this.searchQuery = '',
    this.messages = const [],
  });

  final CarpoolStatus status;
  final int tabIndex;
  final String searchQuery;
  final List<CarpoolMessageEntity> messages;

  int get unreadCount => messages.fold(0, (s, m) => s + m.unreadCount);

  /// Tabs: 0 All, 1 Carpool, 2 Group + optional search query filter
  List<CarpoolMessageEntity> get visible {
    Iterable<CarpoolMessageEntity> filtered;
    switch (tabIndex) {
      case 1:
        filtered = messages.where(
          (m) => m.hasRideInfo || m.category == CarpoolMessageCategory.rides,
        );
        break;
      case 2:
        filtered = messages.where((m) => m.isGroup);
        break;
      default:
        filtered = messages;
    }

    final q = searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      filtered = filtered.where(
        (m) =>
            m.senderName.toLowerCase().contains(q) ||
            m.preview.toLowerCase().contains(q) ||
            (m.rideRoute?.toLowerCase().contains(q) ?? false),
      );
    }
    return filtered.toList();
  }

  CarpoolMessageEntity? findById(String id) {
    for (final m in messages) {
      if (m.id == id) return m;
    }
    return null;
  }

  CarpoolMessagesState copyWith({
    CarpoolStatus? status,
    int? tabIndex,
    String? searchQuery,
    List<CarpoolMessageEntity>? messages,
  }) => CarpoolMessagesState(
    status: status ?? this.status,
    tabIndex: tabIndex ?? this.tabIndex,
    searchQuery: searchQuery ?? this.searchQuery,
    messages: messages ?? this.messages,
  );

  @override
  List<Object?> get props => [status, tabIndex, searchQuery, messages];
}

class CarpoolMessagesBloc
    extends Bloc<CarpoolMessagesEvent, CarpoolMessagesState> {
  CarpoolMessagesBloc({required CarpoolGetMessagesUseCase getMessages})
    : _getMessages = getMessages,
      super(const CarpoolMessagesState()) {
    on<CarpoolMessagesStarted>(_onStarted);
    on<CarpoolMessagesTabChanged>(
      (e, emit) => emit(state.copyWith(tabIndex: e.index)),
    );
    on<CarpoolMessagesSearchChanged>(
      (e, emit) => emit(state.copyWith(searchQuery: e.query)),
    );
    on<CarpoolMessageMarkedRead>(_onMarkedRead);
    on<CarpoolChatMessageSent>(_onMessageSent);
  }

  final CarpoolGetMessagesUseCase _getMessages;

  Future<void> _onStarted(
    CarpoolMessagesStarted e,
    Emitter<CarpoolMessagesState> emit,
  ) async {
    emit(state.copyWith(status: CarpoolStatus.loading));
    try {
      final list = await _getMessages(const CarpoolNoParams());
      emit(state.copyWith(status: CarpoolStatus.success, messages: list));
    } catch (_) {
      emit(state.copyWith(status: CarpoolStatus.failure));
    }
  }

  void _onMarkedRead(
    CarpoolMessageMarkedRead e,
    Emitter<CarpoolMessagesState> emit,
  ) {
    final updated = state.messages.map((m) {
      if (m.id == e.messageId && m.unreadCount > 0) {
        return m.copyWith(unreadCount: 0);
      }
      return m;
    }).toList();
    emit(state.copyWith(messages: updated));
  }

  void _onMessageSent(
    CarpoolChatMessageSent e,
    Emitter<CarpoolMessagesState> emit,
  ) {
    final trimmed = e.text.trim();
    if (trimmed.isEmpty) return;

    final now = DateTime.now();
    final hour12 = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final minute = now.minute.toString().padLeft(2, '0');
    final period = now.hour >= 12 ? 'PM' : 'AM';
    final formattedTime = '$hour12:$minute $period';

    final newBubble = CarpoolChatBubbleEntity(
      id: 'c_${now.millisecondsSinceEpoch}',
      text: trimmed,
      time: formattedTime,
      isMe: true,
      isRead: true,
    );

    bool found = false;
    final updated = state.messages.map((m) {
      if (m.id == e.messageId) {
        found = true;
        return m.copyWith(
          preview: trimmed,
          timeAgo: formattedTime,
          unreadCount: 0,
          chatHistory: [...m.chatHistory, newBubble],
        );
      }
      return m;
    }).toList();

    if (!found && e.fallbackMessage != null) {
      updated.insert(
        0,
        e.fallbackMessage!.copyWith(
          preview: trimmed,
          timeAgo: formattedTime,
          unreadCount: 0,
          chatHistory: [...e.fallbackMessage!.chatHistory, newBubble],
        ),
      );
    }

    emit(state.copyWith(messages: updated));
  }
}
