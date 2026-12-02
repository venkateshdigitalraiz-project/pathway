import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasources/carpool_mock_data_source.dart';
import '../../data/datasources/carpool_settings_local_data_source.dart';
import '../../data/datasources/carpool_settings_remote_data_source.dart';
import '../../data/repositories/carpool_booking_chat_repository_impl.dart';
import '../../data/repositories/carpool_repository_impl.dart';
import '../../data/repositories/carpool_settings_repository_impl.dart';
import '../../domain/entities/carpool_entities.dart';
import '../../domain/usecases/carpool_usecases.dart';
import '../../domain/usecases/get_booking_chat_usecase.dart';
import '../../domain/usecases/get_carpool_settings_usecase.dart';
import '../../domain/usecases/send_booking_chat_message_usecase.dart';
import '../bloc/carpool_booking_chat_bloc.dart';
import '../bloc/carpool_messages_bloc.dart';
import '../bloc/carpool_settings_bloc.dart';
import 'carpool_safety_advisory_alert.dart';

/// WhatsApp-style Chat Detail Page opened when any item is tapped
/// from [CarpoolMessagesPage] or a passenger booking card in [MyPublishRideDetailsPage].
///
/// When [bookingId] is provided, it executes `GET /api/carpool/bookings/:id/chat`
/// via [CarpoolBookingChatBloc] following Clean Architecture.
class CarpoolChatDetailPage extends StatelessWidget {
  final CarpoolMessageEntity message;
  final CarpoolMessagesBloc? bloc;
  final String? bookingId;
  final CarpoolBookingChatBloc? bookingChatBloc;

  const CarpoolChatDetailPage({
    super.key,
    required this.message,
    this.bloc,
    this.bookingId,
    this.bookingChatBloc,
  });

  @override
  Widget build(BuildContext context) {
    Widget child = _CarpoolChatDetailView(
      initialMessage: message,
      bookingId: bookingId,
    );

    if (bookingId != null && bookingId!.trim().isNotEmpty) {
      if (bookingChatBloc != null) {
        child = BlocProvider.value(value: bookingChatBloc!, child: child);
      } else {
        child = BlocProvider<CarpoolBookingChatBloc>(
          create: (_) {
            final repo = CarpoolBookingChatRepositoryImpl();
            return CarpoolBookingChatBloc(
              getBookingChat: GetBookingChatUseCase(repo),
              sendBookingChatMessage: SendBookingChatMessageUseCase(repo),
              markBookingChatRead: MarkBookingChatReadUseCase(repo),
            )..add(CarpoolBookingChatStarted(bookingId: bookingId!));
          },
          child: child,
        );
      }
    }

    try {
      context.read<CarpoolSettingsBloc>();
    } catch (_) {
      child = BlocProvider<CarpoolSettingsBloc>(
        create: (_) => CarpoolSettingsBloc(
          getCarpoolSettings: GetCarpoolSettingsUseCase(
            CarpoolSettingsRepositoryImpl(
              remoteDataSource: CarpoolSettingsRemoteDataSourceImpl(),
              localDataSource: CarpoolSettingsLocalDataSource(),
            ),
          ),
        )..add(const FetchCarpoolSettingsEvent()),
        child: child,
      );
    }

    if (bloc != null) {
      return BlocProvider.value(value: bloc!, child: child);
    }
    try {
      context.read<CarpoolMessagesBloc>();
      return child;
    } catch (_) {
      final repo = CarpoolRepositoryImpl(CarpoolMockDataSource());
      return BlocProvider(
        create: (_) =>
            CarpoolMessagesBloc(getMessages: CarpoolGetMessagesUseCase(repo))
              ..add(const CarpoolMessagesStarted()),
        child: child,
      );
    }
  }
}

class _CarpoolChatDetailView extends StatefulWidget {
  final CarpoolMessageEntity initialMessage;
  final String? bookingId;

  const _CarpoolChatDetailView({required this.initialMessage, this.bookingId});

  @override
  State<_CarpoolChatDetailView> createState() => _CarpoolChatDetailViewState();
}

class _CarpoolChatDetailViewState extends State<_CarpoolChatDetailView> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _hasText = false;
  bool _hideSafetyAlert = false;
  Timer? _typingTimer;

  @override
  void initState() {
    super.initState();
    _textController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final hasText = _textController.text.trim().isNotEmpty;
    if (hasText != _hasText) {
      setState(() => _hasText = hasText);
    }

    if (widget.bookingId != null && widget.bookingId!.trim().isNotEmpty) {
      final chatBloc = context.read<CarpoolBookingChatBloc>();
      if (hasText) {
        chatBloc.add(const CarpoolBookingChatTypingChanged(true));
        _typingTimer?.cancel();
        _typingTimer = Timer(const Duration(seconds: 2), () {
          if (mounted) {
            chatBloc.add(const CarpoolBookingChatTypingChanged(false));
          }
        });
      } else {
        _typingTimer?.cancel();
        chatBloc.add(const CarpoolBookingChatTypingChanged(false));
      }
    }
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _textController.removeListener(_onTextChanged);
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage(BuildContext context, CarpoolMessageEntity activeMessage) {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    if (widget.bookingId != null && widget.bookingId!.trim().isNotEmpty) {
      context.read<CarpoolBookingChatBloc>().add(
        CarpoolBookingChatSendMessageRequested(
          bookingId: widget.bookingId!,
          message: text,
          messageType: 'text',
        ),
      );
    }

    context.read<CarpoolMessagesBloc>().add(
      CarpoolChatMessageSent(
        messageId: activeMessage.id,
        text: text,
        fallbackMessage: activeMessage,
      ),
    );
    _textController.clear();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showActionSnack(BuildContext context, String label) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(label),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Widget _buildSafetyAdvisoryBanner() {
    if (_hideSafetyAlert) return const SizedBox.shrink();
    return BlocBuilder<CarpoolSettingsBloc, CarpoolSettingsState>(
      builder: (context, settingsState) {
        final alerts = CarpoolSafetyAdvisoryAlert.filterAdvancePaymentAlerts(
          settingsState.settings.safetyAdvisories,
        );
        if (alerts.isEmpty) return const SizedBox.shrink();
        return CarpoolSafetyAdvisoryAlert(
          advisory: alerts.first,
          compact: true,
          onDismiss: () => setState(() => _hideSafetyAlert = true),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.bookingId != null && widget.bookingId!.trim().isNotEmpty) {
      return BlocConsumer<CarpoolBookingChatBloc, CarpoolBookingChatState>(
        listenWhen: (previous, current) {
          if (current is CarpoolBookingChatLoaded &&
              current.sendError != null &&
              current.sendError!.isNotEmpty) {
            return true;
          }
          if (previous is CarpoolBookingChatLoaded &&
              current is CarpoolBookingChatLoaded &&
              current.messages.length > previous.messages.length) {
            return true;
          }
          return false;
        },
        listener: (context, state) {
          if (state is CarpoolBookingChatLoaded && state.sendError != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.sendError!),
                backgroundColor: const Color(0xFFEF4444),
                behavior: SnackBarBehavior.floating,
              ),
            );
          } else if (state is CarpoolBookingChatLoaded) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (_scrollController.hasClients) {
                _scrollController.animateTo(
                  _scrollController.position.maxScrollExtent,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                );
              }
            });
          }
        },
        builder: (context, chatState) {
          final activeMessage = widget.initialMessage;
          final bool isRemoteTyping =
              chatState is CarpoolBookingChatLoaded && chatState.isRemoteTyping;
          return Scaffold(
            backgroundColor: const Color(0xFFECE5DD),
            appBar: _buildWhatsAppAppBar(
              context,
              activeMessage,
              isRemoteTyping: isRemoteTyping,
            ),
            body: Container(
              decoration: const BoxDecoration(
                color: Color(0xFFECE5DD),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFEFEAE2), Color(0xFFE7DFD3)],
                ),
              ),
              child: Column(
                children: [
                  _buildSafetyAdvisoryBanner(),
                  Expanded(
                    child: _buildBookingChatBody(
                      context,
                      chatState,
                      activeMessage,
                    ),
                  ),
                  _buildWhatsAppInputBar(context, activeMessage),
                ],
              ),
            ),
          );
        },
      );
    }

    return BlocBuilder<CarpoolMessagesBloc, CarpoolMessagesState>(
      builder: (context, state) {
        final activeMessage =
            state.findById(widget.initialMessage.id) ?? widget.initialMessage;
        final history = activeMessage.chatHistory.isNotEmpty
            ? activeMessage.chatHistory
            : [
                CarpoolChatBubbleEntity(
                  id: 'fallback_${activeMessage.id}',
                  text: activeMessage.preview,
                  time: activeMessage.timeAgo,
                  isMe: false,
                ),
              ];

        return Scaffold(
          backgroundColor: const Color(0xFFECE5DD),
          appBar: _buildWhatsAppAppBar(context, activeMessage),
          body: Container(
            decoration: const BoxDecoration(
              color: Color(0xFFECE5DD),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFEFEAE2), Color(0xFFE7DFD3)],
              ),
            ),
            child: Column(
              children: [
                _buildSafetyAdvisoryBanner(),
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
                    itemCount: history.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return _DateSeparatorChip(
                          label: activeMessage.timeAgo.contains(':')
                              ? 'Today'
                              : activeMessage.timeAgo,
                        );
                      }
                      final bubble = history[index - 1];
                      return _WhatsAppMessageBubble(
                        bubble: bubble,
                        isGroup: activeMessage.isGroup,
                      );
                    },
                  ),
                ),
                _buildWhatsAppInputBar(context, activeMessage),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBookingChatBody(
    BuildContext context,
    CarpoolBookingChatState chatState,
    CarpoolMessageEntity activeMessage,
  ) {
    if (chatState is CarpoolBookingChatLoading ||
        chatState is CarpoolBookingChatInitial) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF008069)),
      );
    }

    if (chatState is CarpoolBookingChatFailure) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.95),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  color: Color(0xFF667781),
                  size: 36,
                ),
                const SizedBox(height: 8),
                Text(
                  chatState.error,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xFF54656F),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF008069),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: () {
                    context.read<CarpoolBookingChatBloc>().add(
                      CarpoolBookingChatStarted(bookingId: widget.bookingId!),
                    );
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final loaded = chatState as CarpoolBookingChatLoaded;
    final bubbles = loaded.messages
        .map(
          (m) => CarpoolChatBubbleEntity(
            id: m.id,
            text: m.message,
            time: m.formattedTime,
            isMe: m.isMe,
            senderName: m.senderName,
            isRead: m.isRead,
          ),
        )
        .toList();

    if (bubbles.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
        children: [
          const _DateSeparatorChip(label: 'Today'),
          _DateSeparatorChip(
            label:
                activeMessage.rideRoute != null &&
                    activeMessage.rideRoute!.isNotEmpty
                ? '${activeMessage.rideRoute!} • Start a conversation'
                : 'No messages yet. Say hello!',
          ),
        ],
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      itemCount: bubbles.length + (loaded.hasMore ? 2 : 1),
      itemBuilder: (context, index) {
        if (loaded.hasMore && index == 0) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  backgroundColor: Colors.white.withOpacity(0.9),
                  foregroundColor: const Color(0xFF008069),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                onPressed: loaded.isLoadingMore
                    ? null
                    : () {
                        context.read<CarpoolBookingChatBloc>().add(
                          CarpoolBookingChatLoadOlderRequested(
                            bookingId: widget.bookingId!,
                          ),
                        );
                      },
                icon: loaded.isLoadingMore
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF008069),
                        ),
                      )
                    : const Icon(Icons.history_rounded, size: 16),
                label: Text(
                  loaded.isLoadingMore ? 'Loading...' : 'Load older messages',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        }

        final dateIndex = loaded.hasMore ? 1 : 0;
        if (index == dateIndex) {
          return const _DateSeparatorChip(label: 'Today');
        }

        final bubbleIndex = index - (loaded.hasMore ? 2 : 1);
        final bubble = bubbles[bubbleIndex];
        return _WhatsAppMessageBubble(
          bubble: bubble,
          isGroup: activeMessage.isGroup,
        );
      },
    );
  }

  PreferredSizeWidget _buildWhatsAppAppBar(
    BuildContext context,
    CarpoolMessageEntity activeMessage, {
    bool isRemoteTyping = false,
  }) {
    return AppBar(
      backgroundColor: const Color(0xFF008069),
      foregroundColor: Colors.white,
      elevation: 1,
      titleSpacing: 0,
      leadingWidth: 36,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded, size: 22),
        onPressed: () => Navigator.of(context).pop(),
        padding: const EdgeInsets.only(left: 6),
      ),
      title: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              _WhatsAppAvatar(message: activeMessage, size: 38),
              if (activeMessage.isOnline)
                Positioned(
                  right: -1,
                  bottom: -1,
                  child: Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: const Color(0xFF25D366),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF008069),
                        width: 1.8,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        activeMessage.senderName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ),
                    if (activeMessage.isGroup) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.directions_car_rounded,
                        size: 15,
                        color: Color(0xFFBAE6FD),
                      ),
                    ],
                  ],
                ),
                Text(
                  isRemoteTyping ? 'typing...' : activeMessage.subtitleStatus,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isRemoteTyping
                        ? const Color(0xFF25D366)
                        : const Color(0xFFD9F3ED),
                    fontSize: 12,
                    fontWeight: isRemoteTyping
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWhatsAppInputBar(
    BuildContext context,
    CarpoolMessageEntity activeMessage,
  ) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Container(
                constraints: const BoxConstraints(minHeight: 46),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.emoji_emotions_outlined,
                        color: Color(0xFF667781),
                        size: 22,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      onPressed: () =>
                          _showActionSnack(context, 'Emoji picker'),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: TextField(
                        controller: _textController,
                        minLines: 1,
                        maxLines: 4,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(2000),
                        ],
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) =>
                            _sendMessage(context, activeMessage),
                        style: const TextStyle(
                          fontSize: 15,
                          color: Color(0xFF111B21),
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Message',
                          hintStyle: TextStyle(
                            color: Color(0xFF667781),
                            fontSize: 15.5,
                          ),
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () {
                if (_hasText) {
                  _sendMessage(context, activeMessage);
                } else {
                  _showActionSnack(context, 'Hold to record voice note');
                }
              },
              child: Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: Color(0xFF00A884),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x3300A884),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  _hasText ? Icons.send_rounded : Icons.mic_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WhatsAppAvatar extends StatelessWidget {
  final CarpoolMessageEntity message;
  final double size;

  const _WhatsAppAvatar({required this.message, required this.size});

  @override
  Widget build(BuildContext context) {
    final initial = message.senderName.isNotEmpty
        ? message.senderName[0].toUpperCase()
        : '?';

    if (message.avatarUrl != null && message.avatarUrl!.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          message.avatarUrl!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallbackAvatar(initial),
        ),
      );
    }
    return _fallbackAvatar(initial);
  }

  Widget _fallbackAvatar(String initial) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: message.isGroup
            ? const Color(0xFFDBEAFE)
            : const Color(0xFFE2E8F0),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: message.isGroup
          ? Icon(
              Icons.groups_rounded,
              color: const Color(0xFF0A74FF),
              size: size * 0.55,
            )
          : Text(
              initial,
              style: TextStyle(
                color: const Color(0xFF0F172A),
                fontWeight: FontWeight.w700,
                fontSize: size * 0.42,
              ),
            ),
    );
  }
}

class _DateSeparatorChip extends StatelessWidget {
  final String label;

  const _DateSeparatorChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFFFF).withOpacity(0.92),
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF54656F),
          ),
        ),
      ),
    );
  }
}

class _WhatsAppMessageBubble extends StatelessWidget {
  final CarpoolChatBubbleEntity bubble;
  final bool isGroup;

  const _WhatsAppMessageBubble({required this.bubble, required this.isGroup});

  @override
  Widget build(BuildContext context) {
    final isMe = bubble.isMe;
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.fromLTRB(12, 8, 10, 6),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFFD9FDD3) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(isMe ? 14 : 4),
            topRight: Radius.circular(isMe ? 4 : 14),
            bottomLeft: const Radius.circular(14),
            bottomRight: const Radius.circular(14),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isMe && isGroup && bubble.senderName != null) ...[
              Text(
                bubble.senderName!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0A74FF),
                ),
              ),
              const SizedBox(height: 2),
            ],
            Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 8,
              runSpacing: 2,
              children: [
                Text(
                  bubble.text,
                  style: const TextStyle(
                    fontSize: 14.5,
                    color: Color(0xFF111B21),
                    height: 1.32,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      bubble.time,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFF667781),
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 3),
                      Icon(
                        Icons.done_all_rounded,
                        size: 15,
                        color: bubble.isRead
                            ? const Color(0xFF2196F3)
                            : const Color(0xFF9CA3AF),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
