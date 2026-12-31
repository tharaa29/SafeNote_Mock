import 'package:material_ui/material_ui.dart';

import '../models/incident.dart';
import '../utils/date_time_utils.dart';
import 'category_badge.dart';
import 'incident_status_widgets.dart';
import 'photo_attachment_section.dart';

/// Organized, reusable card displaying a single submitted SafeNote incident report.
class IncidentCard extends StatelessWidget {
  const IncidentCard({
    super.key,
    required this.incident,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.useRelativeTime = false,
  });

  final Incident incident;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool useRelativeTime;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final severityColor = IncidentPalette.forSeverity(incident.severity);
    final timestamp = incident.occurredAt ?? incident.createdAt;
    final timeLabel = useRelativeTime
        ? DateTimeUtils.formatRelative(timestamp)
        : DateTimeUtils.formatDateTime(timestamp);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Subtle priority accent bar on left edge
              Container(
                width: 4,
                color: severityColor,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header: ID, Category badge, Status badge
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: colors.primaryContainer.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              incident.id,
                              style: textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: colors.onPrimaryContainer,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: CategoryBadge(categoryLabel: incident.category),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IncidentStatusBadge(status: incident.status),
                          if (onEdit != null || onDelete != null)
                            SizedBox(
                              width: 28,
                              height: 28,
                              child: PopupMenuButton<String>(
                                tooltip: 'Report options',
                                padding: EdgeInsets.zero,
                                iconSize: 19,
                                onSelected: (action) {
                                  if (action == 'edit') onEdit?.call();
                                  if (action == 'delete') onDelete?.call();
                                },
                                itemBuilder: (context) => [
                                  if (onEdit != null)
                                    const PopupMenuItem<String>(
                                      value: 'edit',
                                      child: Row(
                                        children: [
                                          Icon(Icons.edit_outlined, size: 18),
                                          SizedBox(width: 8),
                                          Text('Edit'),
                                        ],
                                      ),
                                    ),
                                  if (onDelete != null)
                                    PopupMenuItem<String>(
                                      value: 'delete',
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.delete_outline_rounded,
                                            size: 18,
                                            color: colors.error,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Delete',
                                            style: TextStyle(color: colors.error),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Title & description
                      Text(
                        incident.title,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        incident.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          height: 1.38,
                        ),
                      ),

                      IncidentPhotoStrip(photos: incident.photos),

                      const SizedBox(height: 12),
                      const Divider(height: 1),
                      const SizedBox(height: 10),

                      // Footer metadata row 1: Location + Priority badge
                      Row(
                        children: [
                          Icon(
                            incident.hasCoordinates
                                ? Icons.gps_fixed_rounded
                                : Icons.location_on_outlined,
                            size: 14,
                            color: incident.hasCoordinates
                                ? colors.primary
                                : colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              incident.hasCoordinates
                                  ? '${incident.location} · GPS'
                                  : incident.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                color: incident.hasCoordinates
                                    ? colors.primary
                                    : colors.onSurfaceVariant,
                                fontWeight: incident.hasCoordinates
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IncidentSeverityBadge(severity: incident.severity),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Footer metadata row 2: Timestamp + reporter/photo count
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 13,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              timeLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                          if (incident.photos.isNotEmpty) ...[
                            Icon(
                              Icons.photo_outlined,
                              size: 13,
                              color: colors.onSurfaceVariant,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${incident.photos.length}',
                              style: textTheme.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Icon(
                            incident.isAnonymous
                                ? Icons.visibility_off_outlined
                                : Icons.person_outline_rounded,
                            size: 13,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            incident.displayReporter,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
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
