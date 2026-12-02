import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/carpool_status.dart';
import '../../data/datasources/carpool_settings_local_data_source.dart';
import '../../domain/entities/carpool_settings_entity.dart';
import '../bloc/carpool_profile_bloc.dart';
import '../bloc/carpool_settings_bloc.dart';
import '../widgets/carpool_safety_advisory_alert.dart';

/// Clean Architecture Carpool Settings Screen.
/// Dynamically connects to CarpoolSettingsBloc (and /api/settings/carpool)
/// to display active Safety Advisories, Cancellation Policy, Fare Limits, and Preferences.
class CarpoolSettingsPage extends StatelessWidget {
  final CarpoolSettingsBloc? settingsBloc;
  final CarpoolProfileBloc? profileBloc;

  const CarpoolSettingsPage({super.key, this.settingsBloc, this.profileBloc});

  @override
  Widget build(BuildContext context) {
    Widget content = const _SettingsView();

    if (profileBloc != null) {
      content = BlocProvider.value(value: profileBloc!, child: content);
    }
    if (settingsBloc != null) {
      content = BlocProvider.value(value: settingsBloc!, child: content);
    }

    return content;
  }
}

class _SettingsView extends StatelessWidget {
  const _SettingsView();

  void _snack(BuildContext c, String name) {
    ScaffoldMessenger.of(c).showSnackBar(
      SnackBar(
        content: Text('$name is up to date'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Clean Architecture with BLoC: Retrieve dynamic settings from CarpoolSettingsBloc
    CarpoolSettingsEntity settings = CarpoolSettingsStorage.current;
    bool isLoading = false;

    try {
      final settingsState = context.watch<CarpoolSettingsBloc>().state;
      isLoading = settingsState.status == CarpoolStatus.loading;
      if (settingsState.settings.pricePerKm > 0 ||
          settingsState.settings.safetyAdvisories.isNotEmpty ||
          settingsState.settings.cancellationPolicy.isNotEmpty) {
        settings = settingsState.settings;
      }
    } catch (_) {
      settings = CarpoolSettingsStorage.current;
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFEDE8FF), Color(0xFFF7F5FE), Colors.white],
            stops: [0.0, 0.35, 1.0],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: const Color(0xFF5D24F7),
            onRefresh: () async {
              try {
                context.read<CarpoolSettingsBloc>().add(
                  const FetchCarpoolSettingsEvent(forceRefresh: true),
                );
              } catch (_) {}
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
              children: [
                // ── 1. Top Navigation Bar ─────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          child: const Icon(
                            Icons.arrow_back_rounded,
                            color: Color(0xFF140D43),
                            size: 26,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'Carpool Settings',
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF140D43),
                                letterSpacing: -0.3,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Official safety advisories & platform rules',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF6B658C),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isLoading)
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF5D24F7),
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // ── 2. DYNAMIC SAFETY ADVISORIES (From API Response) ───────
                _buildSafetyAdvisoriesSection(
                  context,
                  settings.safetyAdvisories,
                ),

                const SizedBox(height: 18),

                // ── 3. GENERAL APP PREFERENCES ─────────────────────────────
                _buildAppPreferencesCard(context),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════════════
  // 1. DYNAMIC SAFETY ADVISORIES SECTION
  // ════════════════════════════════════════════════════════════════════════════
  Widget _buildSafetyAdvisoriesSection(
    BuildContext context,
    List<CarpoolSafetyAdvisoryEntity> advisories,
  ) {
    final filteredAdvisories =
        CarpoolSafetyAdvisoryAlert.filterAdvancePaymentAlerts(advisories);

    if (filteredAdvisories.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFEDE8FF)),
        ),
        child: const Row(
          children: [
            Icon(Icons.shield_outlined, color: Color(0xFF10B981), size: 22),
            SizedBox(width: 10),
            Text(
              'No active safety advisories currently reported.',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF6B658C),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.security_rounded,
                size: 15,
                color: Color(0xFFDC2626),
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Safety & Security Advisories',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Color(0xFF140D43),
                letterSpacing: -0.2,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Text(
                '${filteredAdvisories.length} Active Alert',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFDC2626),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...filteredAdvisories.map(
          (adv) => CarpoolSafetyAdvisoryAlert(advisory: adv),
        ),
      ],
    );
  }

  // ════════════════════════════════════════════════════════════════════════════
  // 2. GENERAL APP PREFERENCES CARD
  // ════════════════════════════════════════════════════════════════════════════
  Widget _buildAppPreferencesCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFEDE8FF), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5D24F7).withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Column(
          children: [
            _SettingsRow(
              icon: Icons.notifications_rounded,
              title: 'Notification Settings',
              subtitle: 'Ride alerts & push messages',
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF8B85A8),
                size: 20,
              ),
              onTap: () => _snack(context, 'Notifications'),
            ),
            const _SettingsDivider(),

            _SettingsRow(
              icon: Icons.translate_rounded,
              title: 'Language',
              subtitle: 'English (US)',
              onTap: () => _snack(context, 'Language'),
            ),
            const _SettingsDivider(),

            _SettingsRow(
              icon: Icons.help_outline_rounded,
              title: 'Help & Support',
              subtitle: 'FAQs & dispute assistance',
              onTap: () => _snack(context, 'Help & Support'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: Color(0xFFF3EFFF),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: const Color(0xFF5D24F7), size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                      color: Color(0xFF140D43),
                      letterSpacing: -0.2,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        color: Color(0xFF6B658C),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            trailing ??
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF8B85A8),
                  size: 20,
                ),
          ],
        ),
      ),
    );
  }
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, thickness: 1, color: Color(0xFFF3F0FD));
  }
}
