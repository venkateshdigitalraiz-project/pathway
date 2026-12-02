import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasources/carpool_mock_data_source.dart';
import '../../data/repositories/carpool_repository_impl.dart';
import '../../domain/entities/carpool_entities.dart';
import '../../domain/usecases/carpool_usecases.dart';
import '../bloc/carpool_messages_bloc.dart';
import '../widgets/carpool_chat_detail_page.dart';

/// Clean Architecture Carpool Chat Screen with three tabs:
/// **All | Carpool | Group**
///
/// Connects to [CarpoolMessagesBloc] for tab filtering, search, unread state,
/// and navigates to [CarpoolChatDetailPage] on conversation tap.
class CarpoolMessagesPage extends StatelessWidget {
  final CarpoolMessagesBloc? bloc;

  const CarpoolMessagesPage({super.key, this.bloc});

  @override
  Widget build(BuildContext context) {
    if (bloc != null) {
      return BlocProvider.value(
        value: bloc!,
        child: const _MessagesView(),
      );
    }
    try {
      context.read<CarpoolMessagesBloc>();
      return const _MessagesView();
    } catch (_) {
      final repo = CarpoolRepositoryImpl(CarpoolMockDataSource());
      return BlocProvider(
        create: (_) => CarpoolMessagesBloc(
          getMessages: CarpoolGetMessagesUseCase(repo),
        )..add(const CarpoolMessagesStarted()),
        child: const _MessagesView(),
      );
    }
  }
}

class _MessagesView extends StatefulWidget {
  const _MessagesView();

  @override
  State<_MessagesView> createState() => _MessagesViewState();
}

class _MessagesViewState extends State<_MessagesView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openChatDetail(BuildContext context, CarpoolMessageEntity message) {
    final bloc = context.read<CarpoolMessagesBloc>();
    bloc.add(CarpoolMessageMarkedRead(message.id));

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CarpoolChatDetailPage(
          message: message,
          bloc: bloc,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFEAF2FF),
              Color(0xFFF6F9FF),
              Color(0xFFFFFFFF),
            ],
            stops: [0.0, 0.28, 1.0],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: BlocBuilder<CarpoolMessagesBloc, CarpoolMessagesState>(
            builder: (context, state) {
              final visibleList = state.visible;
              final totalUnread = state.unreadCount;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Clean Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                    child: Row(
                      children: [
                        const Text(
                          'Messages',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                            letterSpacing: -0.4,
                          ),
                        ),
                        if (totalUnread > 0) ...[
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0A74FF),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$totalUnread new',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // 2. Clean Search Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: _buildSearchBar(context, state.searchQuery),
                  ),

                  const SizedBox(height: 14),

                  // 3. Three Simple Tabs: All | Carpool | Group
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: _ChatTabsBar(
                      selectedIndex: state.tabIndex,
                      onTabSelected: (idx) {
                        context.read<CarpoolMessagesBloc>().add(
                              CarpoolMessagesTabChanged(idx),
                            );
                      },
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 4. Conversation List
                  Expanded(
                    child: visibleList.isEmpty
                        ? _buildEmptyState(state.tabIndex)
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(18, 2, 18, 24),
                            itemCount: visibleList.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final msg = visibleList[index];
                              return _ConversationCard(
                                message: msg,
                                showCarpoolDetails:
                                    state.tabIndex == 1 || msg.hasRideInfo,
                                onTap: () => _openChatDetail(context, msg),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context, String currentQuery) {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE4ECF7), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) {
          context.read<CarpoolMessagesBloc>().add(
                CarpoolMessagesSearchChanged(value),
              );
        },
        style: const TextStyle(
          fontSize: 14.5,
          color: Color(0xFF0F172A),
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: 'Search chats or routes...',
          hintStyle: const TextStyle(
            color: Color(0xFF94A3B8),
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: Color(0xFF64748B),
            size: 20,
          ),
          suffixIcon: currentQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    color: Color(0xFF94A3B8),
                    size: 18,
                  ),
                  onPressed: () {
                    _searchController.clear();
                    context.read<CarpoolMessagesBloc>().add(
                          const CarpoolMessagesSearchChanged(''),
                        );
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }

  Widget _buildEmptyState(int tabIndex) {
    final String label;
    switch (tabIndex) {
      case 1:
        label = 'No carpool ride conversations yet.';
        break;
      case 2:
        label = 'No group conversations yet.';
        break;
      default:
        label = 'No conversations found.';
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              tabIndex == 1
                  ? Icons.directions_car_outlined
                  : (tabIndex == 2
                      ? Icons.groups_outlined
                      : Icons.chat_bubble_outline_rounded),
              size: 42,
              color: const Color(0xFF94A3B8),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Three clean segmented tabs: All | Carpool | Group
class _ChatTabsBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  const _ChatTabsBar({
    required this.selectedIndex,
    required this.onTabSelected,
  });

  static const _tabs = [
    (label: 'All', icon: Icons.forum_rounded),
    (label: 'Carpool', icon: Icons.directions_car_rounded),
    (label: 'Group', icon: Icons.groups_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE6EEF9),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: List.generate(_tabs.length, (index) {
          final tab = _tabs[index];
          final isSelected = selectedIndex == index;

          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onTabSelected(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: const Color(0xFF0F172A).withOpacity(0.06),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      tab.icon,
                      size: 16,
                      color: isSelected
                          ? const Color(0xFF0A74FF)
                          : const Color(0xFF64748B),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      tab.label,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w600,
                        color: isSelected
                            ? const Color(0xFF0F172A)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Rounded conversation card with subtle shadow, online dot, unread highlight,
/// compact carpool route/date/role info, or group member count.
class _ConversationCard extends StatelessWidget {
  final CarpoolMessageEntity message;
  final bool showCarpoolDetails;
  final VoidCallback onTap;

  const _ConversationCard({
    required this.message,
    required this.showCarpoolDetails,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasUnread = message.unreadCount > 0;

    return Material(
      color: hasUnread ? const Color(0xFFFDFEFF) : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: hasUnread
                  ? const Color(0xFFCCE0FF)
                  : const Color(0xFFEDF2FA),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withOpacity(0.035),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 1. Avatar with online indicator
              _ChatAvatarWithDot(message: message),
              const SizedBox(width: 13),

              // 2. Title, optional Carpool/Group info, and message preview
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            message.senderName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: const Color(0xFF0F172A),
                              fontWeight:
                                  hasUnread ? FontWeight.w800 : FontWeight.w700,
                              fontSize: 15.5,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        if (message.isGroup && message.memberCount > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${message.memberCount} members',
                              style: const TextStyle(
                                color: Color(0xFF0A74FF),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ] else if (message.participantRole != null &&
                            message.participantRole!.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              message.participantRole!,
                              style: const TextStyle(
                                color: Color(0xFF475569),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),

                    // Compact Carpool Route & Date/Time subtitle
                    if (showCarpoolDetails && message.hasRideInfo) ...[
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.route_rounded,
                                size: 13,
                                color: Color(0xFF0A74FF),
                              ),
                              const SizedBox(width: 3),
                              Text(
                                message.rideRoute!,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF0A74FF),
                                ),
                              ),
                            ],
                          ),
                          if (message.rideDate != null ||
                              message.departureTime != null)
                            Text(
                              '• ${[
                                if (message.rideDate != null) message.rideDate!,
                                if (message.departureTime != null)
                                  message.departureTime!,
                              ].join(', ')}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF64748B),
                              ),
                            ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 4),
                    Text(
                      message.preview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: hasUnread
                            ? const Color(0xFF1E293B)
                            : const Color(0xFF64748B),
                        fontWeight:
                            hasUnread ? FontWeight.w600 : FontWeight.w400,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),

              // 3. Timestamp & Unread Badge
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    message.timeAgo,
                    style: TextStyle(
                      color: hasUnread
                          ? const Color(0xFF0A74FF)
                          : const Color(0xFF64748B),
                      fontWeight:
                          hasUnread ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (hasUnread)
                    Container(
                      constraints: const BoxConstraints(minWidth: 21),
                      height: 21,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A74FF),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Text(
                        '${message.unreadCount}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                          height: 1.0,
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 21),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatAvatarWithDot extends StatelessWidget {
  final CarpoolMessageEntity message;

  const _ChatAvatarWithDot({required this.message});

  @override
  Widget build(BuildContext context) {
    final initial = message.senderName.isNotEmpty
        ? message.senderName[0].toUpperCase()
        : '?';

    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipOval(
          child: message.avatarUrl != null && message.avatarUrl!.isNotEmpty
              ? Image.network(
                  message.avatarUrl!,
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _fallback(initial),
                )
              : _fallback(initial),
        ),
        if (message.isOnline)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 13,
              height: 13,
              decoration: BoxDecoration(
                color: const Color(0xFF22C55E),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
      ],
    );
  }

  Widget _fallback(String initial) {
    return Container(
      width: 50,
      height: 50,
      color: message.isGroup
          ? const Color(0xFFDBEAFE)
          : const Color(0xFFE2E8F0),
      alignment: Alignment.center,
      child: message.isGroup
          ? const Icon(
              Icons.groups_rounded,
              color: Color(0xFF0A74FF),
              size: 26,
            )
          : Text(
              initial,
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
    );
  }
}
