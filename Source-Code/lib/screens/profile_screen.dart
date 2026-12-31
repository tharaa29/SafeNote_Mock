import 'package:material_ui/material_ui.dart';

import '../models/incident.dart';
import '../models/user_profile.dart';
import '../services/incident_service.dart';
import '../theme/app_theme.dart';
import '../widgets/edit_profile_sheet.dart';
import '../widgets/safenote_logo.dart';

/// User profile management, Dark Mode / theme settings, notifications, and logout.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onPreviewSplash,
    required this.onPreviewOnboarding,
    required this.incidents,
    this.userProfile,
    this.onUpdateProfile,
    required this.onSignOut,
    this.notificationsEnabled = true,
    this.onNotificationsEnabledChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final VoidCallback onPreviewSplash;
  final VoidCallback onPreviewOnboarding;
  final List<Incident> incidents;
  final UserProfile? userProfile;
  final ValueChanged<UserProfile>? onUpdateProfile;
  final VoidCallback onSignOut;
  final bool notificationsEnabled;
  final ValueChanged<bool>? onNotificationsEnabledChanged;

  String _initials() {
    final name = userProfile?.fullName.trim() ?? '';
    if (name.isEmpty) {
      final email = userProfile?.email ?? 'S';
      return email.isNotEmpty ? email[0].toUpperCase() : 'S';
    }
    final parts = name.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Future<void> _openEditProfile(BuildContext context) async {
    if (onUpdateProfile == null) return;
    final initial = userProfile ??
        const UserProfile(
          fullName: '',
          username: '',
          email: 'user@safenote.app',
        );
    final updated = await showEditProfileSheet(
      context,
      initialProfile: initial,
    );
    if (updated != null) {
      onUpdateProfile!(updated);
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final colors = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(Icons.logout_rounded, color: colors.error, size: 30),
        title: const Text('Log out of SafeNote?'),
        content: const Text(
          'Your encrypted incident reports remain safely stored on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      onSignOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final counts = IncidentCounts.fromList(incidents);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile & Settings'),
        actions: [
          if (onUpdateProfile != null)
            IconButton(
              onPressed: () => _openEditProfile(context),
              tooltip: 'Edit profile',
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
        children: [
          // User profile header card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    width: 74,
                    height: 74,
                    decoration: const BoxDecoration(
                      gradient: AppTheme.brandGradient,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _initials(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    userProfile?.displayName ?? 'SafeNote User',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colors.onSurface,
                    ),
                  ),
                  if (userProfile != null && userProfile!.username.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      '@${userProfile!.username}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (userProfile != null && userProfile!.email.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      userProfile!.email,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (userProfile != null && userProfile!.phone.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      userProfile!.phone,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (onUpdateProfile != null) ...[
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: () => _openEditProfile(context),
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      label: const Text('Edit Profile'),
                    ),
                  ],
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _MiniStat(label: 'Total', value: '${counts.total}'),
                      _MiniStat(label: 'Pending', value: '${counts.pending}'),
                      _MiniStat(label: 'In Progress', value: '${counts.ongoing}'),
                      _MiniStat(label: 'Resolved', value: '${counts.resolved}'),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFF16A34A).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.enhanced_encryption_rounded,
                  color: Color(0xFF16A34A),
                ),
              ),
              title: Text(
                'Secure Local Database',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
              subtitle: Text(
                '${counts.total} encrypted record${counts.total == 1 ? '' : 's'} · Schema v2 · Integrity verified',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),
          Text(
            'Appearance',
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile.adaptive(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  secondary: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                      color: colors.primary,
                    ),
                  ),
                  title: Text(
                    'Dark Mode',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    isDark
                        ? 'Deep navy theme active'
                        : 'Signature blue-white theme active',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  value: isDark,
                  onChanged: (enabled) => onThemeModeChanged(
                    enabled ? ThemeMode.dark : ThemeMode.light,
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Theme Preference',
                        style: textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<ThemeMode>(
                        showSelectedIcon: false,
                        style: SegmentedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.light,
                            icon: Icon(Icons.light_mode_rounded, size: 18),
                            label: Text('Light', maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            icon: Icon(Icons.dark_mode_rounded, size: 18),
                            label: Text('Dark', maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                          ButtonSegment(
                            value: ThemeMode.system,
                            icon: Icon(Icons.settings_brightness_rounded, size: 18),
                            label: Text('System', maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                        ],
                        selected: {themeMode},
                        onSelectionChanged: (selection) =>
                            onThemeModeChanged(selection.first),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (onNotificationsEnabledChanged != null) ...[
            const SizedBox(height: 20),
            Text(
              'Preferences',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              clipBehavior: Clip.antiAlias,
              child: SwitchListTile.adaptive(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                secondary: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.notifications_active_outlined,
                    color: colors.primary,
                  ),
                ),
                title: Text(
                  'Incident update alerts',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
                subtitle: Text(
                  'Notify when reports are added, updated, or resolved',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                value: notificationsEnabled,
                onChanged: onNotificationsEnabledChanged,
              ),
            ),
          ],

          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.auto_awesome_rounded, color: colors.primary),
                  ),
                  title: Text(
                    'Preview Splash Screen',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    'Replay the SafeNote launch screen',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
                  onTap: onPreviewSplash,
                ),
                const Divider(height: 1, indent: 72),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.waving_hand_rounded, color: colors.primary),
                  ),
                  title: Text(
                    'View Welcome Screens',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    'Revisit the SafeNote onboarding guide',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
                  onTap: onPreviewOnboarding,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.logout_rounded, color: colors.onErrorContainer),
              ),
              title: Text(
                'Log Out',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
              subtitle: Text(
                'Return to the SafeNote login screen',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              trailing: Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
              onTap: () => _confirmLogout(context),
            ),
          ),

          const SizedBox(height: 20),
          const Center(
            child: SafeNoteBrandHeader(
              logoSize: 34,
              subtitle: 'Version 1.0.0 · Blue-White Edition',
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: colors.onSurface,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
