import 'package:material_ui/material_ui.dart';

import '../models/incident.dart';
import '../services/incident_service.dart';
import '../theme/app_theme.dart';

/// Semantic colors for each incident lifecycle status.
abstract final class IncidentPalette {
  static const Color total = AppTheme.primaryBlue;
  static const Color pending = Color(0xFFD97706);
  static const Color ongoing = Color(0xFF0284C7);
  static const Color resolved = Color(0xFF16A34A);

  static Color forStatus(IncidentStatus status) => switch (status) {
        IncidentStatus.pending => pending,
        IncidentStatus.ongoing => ongoing,
        IncidentStatus.resolved => resolved,
      };

  static IconData iconForStatus(IncidentStatus status) => switch (status) {
        IncidentStatus.pending => Icons.schedule_rounded,
        IncidentStatus.ongoing => Icons.autorenew_rounded,
        IncidentStatus.resolved => Icons.check_circle_rounded,
      };

  static Color forSeverity(IncidentSeverity severity) => switch (severity) {
        IncidentSeverity.low => const Color(0xFF64748B),
        IncidentSeverity.medium => const Color(0xFFD97706),
        IncidentSeverity.high => const Color(0xFFEA580C),
        IncidentSeverity.critical => const Color(0xFFDC2626),
      };

  static IconData iconForSeverity(IncidentSeverity severity) => switch (severity) {
        IncidentSeverity.low => Icons.arrow_downward_rounded,
        IncidentSeverity.medium => Icons.remove_rounded,
        IncidentSeverity.high => Icons.arrow_upward_rounded,
        IncidentSeverity.critical => Icons.priority_high_rounded,
      };
}

/// Interactive KPI card displaying a single incident metric (Total / Pending / Ongoing / Resolved).
class IncidentStatCard extends StatelessWidget {
  const IncidentStatCard({
    super.key,
    required this.label,
    required this.count,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final int count;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final cardColor = isSelected
        ? accentColor.withValues(alpha: isDark ? 0.22 : 0.08)
        : (isDark ? AppTheme.darkSurface : Colors.white);
    final borderColor = isSelected ? accentColor : colors.outlineVariant;

    return Material(
      color: cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: borderColor, width: isSelected ? 1.8 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: isDark ? 0.25 : 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: accentColor, size: 20),
                  ),
                  const Spacer(),
                  if (isSelected)
                    Icon(Icons.filter_alt_rounded, color: accentColor, size: 18),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                '$count',
                style: textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  color: colors.onSurface,
                  height: 1.0,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Proportional stacked progress bar showing Pending / Ongoing / Resolved distribution.
class IncidentDistributionBar extends StatelessWidget {
  const IncidentDistributionBar({
    super.key,
    required this.counts,
  });

  final IncidentCounts counts;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final total = counts.total;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Resolution progress',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
                const Spacer(),
                Text(
                  '${(counts.resolutionRate * 100).round()}% resolved',
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: IncidentPalette.resolved,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 10,
                child: total == 0
                    ? Container(color: colors.outlineVariant)
                    : Row(
                        children: [
                          if (counts.pending > 0)
                            Expanded(
                              flex: counts.pending,
                              child: Container(color: IncidentPalette.pending),
                            ),
                          if (counts.ongoing > 0)
                            Expanded(
                              flex: counts.ongoing,
                              child: Container(color: IncidentPalette.ongoing),
                            ),
                          if (counts.resolved > 0)
                            Expanded(
                              flex: counts.resolved,
                              child: Container(color: IncidentPalette.resolved),
                            ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                _LegendDot(
                  color: IncidentPalette.pending,
                  label: 'Pending (${counts.pending})',
                ),
                _LegendDot(
                  color: IncidentPalette.ongoing,
                  label: 'In Progress (${counts.ongoing})',
                ),
                _LegendDot(
                  color: IncidentPalette.resolved,
                  label: 'Resolved (${counts.resolved})',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Compact pill badge representing an [IncidentStatus].
class IncidentStatusBadge extends StatelessWidget {
  const IncidentStatusBadge({super.key, required this.status});

  final IncidentStatus status;

  @override
  Widget build(BuildContext context) {
    final color = IncidentPalette.forStatus(status);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.24 : 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(IncidentPalette.iconForStatus(status), size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact pill badge representing an [IncidentSeverity] priority level.
class IncidentSeverityBadge extends StatelessWidget {
  const IncidentSeverityBadge({super.key, required this.severity});

  final IncidentSeverity severity;

  @override
  Widget build(BuildContext context) {
    final color = IncidentPalette.forSeverity(severity);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.10),
        borderRadius: BorderRadius.circular(999),
        border: severity == IncidentSeverity.critical
            ? Border.all(color: color.withValues(alpha: 0.45))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(IncidentPalette.iconForSeverity(severity), size: 12, color: color),
          const SizedBox(width: 3),
          Text(
            severity.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
