import 'package:material_ui/material_ui.dart';

import '../models/app_notification.dart';
import '../theme/app_theme.dart';
import '../utils/date_time_utils.dart';

/// Displays SafeNote incident update alerts with read/unread tracking,
/// mark-all-read, clear-all, and tap-to-open linked incident details.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({
    super.key,
    required this.notifications,
    required this.onMarkRead,
    required this.onMarkAllRead,
    required this.onClearAll,
    this.onOpenIncidentId,
  });

  final List<AppNotification> notifications;
  final ValueChanged<String> onMarkRead;
  final VoidCallback onMarkAllRead;
  final VoidCallback onClearAll;
  final ValueChanged<String>? onOpenIncidentId;

  Color _accentFor(NotificationType type) => switch (type) {
        NotificationType.created => AppTheme.primaryBlue,
        NotificationType.statusChanged => const Color(0xFF0284C7),
        NotificationType.updated => const Color(0xFF4F46E5),
        NotificationType.deleted => const Color(0xFF64748B),
        NotificationType.criticalAlert => const Color(0xFFDC2626),
        NotificationType.system => AppTheme.primaryBlue,
      };

  IconData _iconFor(NotificationType type) => switch (type) {
        NotificationType.created => Icons.add_alert_rounded,
        NotificationType.statusChanged => Icons.track_changes_rounded,
        NotificationType.updated => Icons.edit_notifications_rounded,
        NotificationType.deleted => Icons.delete_sweep_rounded,
        NotificationType.criticalAlert => Icons.priority_high_rounded,
        NotificationType.system => Icons.notifications_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hasUnread = notifications.any((n) => !n.isRead);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (hasUnread)
            TextButton(
              onPressed: onMarkAllRead,
              child: const Text('Mark all read'),
            ),
          if (notifications.isNotEmpty)
            IconButton(
              onPressed: onClearAll,
              tooltip: 'Clear notifications',
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: notifications.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 32,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: colors.primaryContainer,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            Icons.notifications_none_rounded,
                            size: 32,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'All caught up',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'New incident updates, status changes, and critical alerts will appear here.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
              itemCount: notifications.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = notifications[index];
                final accent = _accentFor(item.type);
                final isDark = Theme.of(context).brightness == Brightness.dark;

                return Card(
                  clipBehavior: Clip.antiAlias,
                  color: !item.isRead
                      ? accent.withValues(alpha: isDark ? 0.14 : 0.05)
                      : null,
                  child: InkWell(
                    onTap: () {
                      onMarkRead(item.id);
                      if (item.incidentId != null && onOpenIncidentId != null) {
                        onOpenIncidentId!(item.incidentId!);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: isDark ? 0.24 : 0.12),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(_iconFor(item.type), color: accent, size: 21),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.title,
                                        style: textTheme.titleSmall?.copyWith(
                                          fontWeight: item.isRead
                                              ? FontWeight.w600
                                              : FontWeight.w800,
                                          color: colors.onSurface,
                                        ),
                                      ),
                                    ),
                                    if (!item.isRead)
                                      Container(
                                        width: 8,
                                        height: 8,
                                        margin: const EdgeInsets.only(left: 6),
                                        decoration: BoxDecoration(
                                          color: colors.primary,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item.message,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    height: 1.38,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Text(
                                      DateTimeUtils.formatRelative(item.createdAt),
                                      style: textTheme.labelSmall?.copyWith(
                                        color: colors.onSurfaceVariant,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    if (item.incidentId != null) ...[
                                      const SizedBox(width: 8),
                                      Text(
                                        '· ${item.incidentId}',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: colors.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
