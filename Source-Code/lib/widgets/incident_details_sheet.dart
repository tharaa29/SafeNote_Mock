import 'package:material_ui/material_ui.dart';

import '../models/incident.dart';
import '../utils/date_time_utils.dart';
import 'category_badge.dart';
import 'incident_status_widgets.dart';
import 'photo_attachment_section.dart';

/// Opens a clean modal bottom sheet displaying the full details of an [Incident].
Future<void> showIncidentDetailsSheet(
  BuildContext context, {
  required Incident incident,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => IncidentDetailsSheet(incident: incident),
  );
}

class IncidentDetailsSheet extends StatelessWidget {
  const IncidentDetailsSheet({
    super.key,
    required this.incident,
  });

  final Incident incident;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final timestamp = incident.occurredAt ?? incident.createdAt;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Badges header
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      incident.id,
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ),
                  CategoryBadge(categoryLabel: incident.category),
                  IncidentStatusBadge(status: incident.status),
                  IncidentSeverityBadge(severity: incident.severity),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                incident.title,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                incident.description,
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
              IncidentPhotoStrip(photos: incident.photos),
              const SizedBox(height: 18),
              const Divider(height: 1),
              const SizedBox(height: 14),
              _DetailRow(
                icon: incident.hasCoordinates
                    ? Icons.gps_fixed_rounded
                    : Icons.location_on_outlined,
                label: 'Location',
                value: incident.hasCoordinates
                    ? '${incident.location}\nGPS: ${incident.formattedCoordinates}'
                    : incident.location,
              ),
              _DetailRow(
                icon: Icons.schedule_rounded,
                label: 'Recorded',
                value: DateTimeUtils.formatDateTime(timestamp),
              ),
              _DetailRow(
                icon: incident.isAnonymous
                    ? Icons.visibility_off_outlined
                    : Icons.person_outline_rounded,
                label: 'Reported by',
                value: !incident.isAnonymous && incident.contactPhone.isNotEmpty
                    ? '${incident.displayReporter} (${incident.contactPhone})'
                    : incident.displayReporter,
              ),
              if (incident.evidenceNote.isNotEmpty)
                _DetailRow(
                  icon: Icons.attach_file_rounded,
                  label: 'Evidence / Reference',
                  value: incident.evidenceNote,
                ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: colors.primaryContainer.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: colors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
