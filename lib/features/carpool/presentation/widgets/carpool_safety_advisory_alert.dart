import 'package:flutter/material.dart';

import '../../domain/entities/carpool_settings_entity.dart';

/// Shared Safety Alert banner/card used in [CarpoolSettingsPage] and
/// [CarpoolChatDetailPage] to highlight the "Beware of Advance Payments"
/// advisory fetched from `/api/settings/carpool`.
class CarpoolSafetyAdvisoryAlert extends StatelessWidget {
  final CarpoolSafetyAdvisoryEntity advisory;
  final bool compact;
  final VoidCallback? onDismiss;

  const CarpoolSafetyAdvisoryAlert({
    super.key,
    required this.advisory,
    this.compact = false,
    this.onDismiss,
  });

  /// Filters the API safetyAdvisories list to only the
  /// "Beware of Advance Payments" advisory.
  static List<CarpoolSafetyAdvisoryEntity> filterAdvancePaymentAlerts(
    List<CarpoolSafetyAdvisoryEntity> advisories,
  ) {
    return advisories.where((adv) {
      final titleLower = adv.title.trim().toLowerCase();
      return titleLower == 'beware of advance payments' ||
          titleLower.contains('advance payment');
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: compact
          ? const EdgeInsets.fromLTRB(12, 10, 12, 4)
          : const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFDF7), Color(0xFFFFFBEB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(compact ? 14 : 18),
        border: Border.all(color: const Color(0xFFFDE68A), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD97706).withOpacity(0.08),
            blurRadius: compact ? 8 : 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(compact ? 13 : 17),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Warm amber-gold alert accent bar
              Container(
                width: 4.5,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(compact ? 11 : 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            padding: EdgeInsets.all(compact ? 6 : 7),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFFDE68A),
                              ),
                            ),
                            child: Icon(
                              Icons.gpp_maybe_rounded,
                              color: const Color(0xFFD97706),
                              size: compact ? 16 : 19,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF3C7),
                                    borderRadius: BorderRadius.circular(5),
                                    border: Border.all(
                                      color: const Color(0xFFFCD34D),
                                    ),
                                  ),
                                  child: const Text(
                                    'SAFETY ALERT',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFFB45309),
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  advisory.title,
                                  style: TextStyle(
                                    fontSize: compact ? 13 : 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF1E293B),
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (onDismiss != null)
                            InkWell(
                              onTap: onDismiss,
                              borderRadius: BorderRadius.circular(8),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: compact ? 7 : 9),
                      Text(
                        advisory.message,
                        style: TextStyle(
                          fontSize: compact ? 11.5 : 12.5,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF475569),
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
