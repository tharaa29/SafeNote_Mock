import 'package:material_ui/material_ui.dart';

import '../models/incident.dart';
import '../models/user_profile.dart';
import '../services/incident_service.dart';
import '../theme/app_theme.dart';
import '../widgets/category_badge.dart';
import '../widgets/incident_status_widgets.dart';
import '../widgets/photo_attachment_section.dart';
import '../widgets/safenote_logo.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
    required this.onOpenReports,
    required this.onOpenAdd,
    required this.incidents,
    this.userProfile,
  });

  final bool isDarkMode;
  final VoidCallback onToggleTheme;
  final VoidCallback onOpenReports;
  final VoidCallback onOpenAdd;
  final List<Incident> incidents;
  final UserProfile? userProfile;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  IncidentStatus? _statusFilter;

  void _selectFilter(IncidentStatus? status) {
    setState(() {
      _statusFilter = _statusFilter == status ? null : status;
    });
  }

  String _formatRelativeTime(DateTime timestamp) {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final counts = IncidentCounts.fromList(widget.incidents);
    final openCriticalCount = widget.incidents
        .where(
          (i) =>
              i.severity == IncidentSeverity.critical &&
              i.status != IncidentStatus.resolved,
        )
        .length;

    final filteredIncidents = _statusFilter == null
        ? widget.incidents
        : widget.incidents.where((item) => item.status == _statusFilter).toList();

    final firstName = widget.userProfile?.firstName ?? '';
    final subtitle = firstName.isNotEmpty
        ? 'Welcome back, $firstName'
        : 'Incident tracking & secure notes';

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: SafeNoteBrandHeader(
                  logoSize: 46,
                  subtitle: subtitle,
                ),
              ),
              IconButton.filledTonal(
                onPressed: widget.onToggleTheme,
                tooltip: widget.isDarkMode
                    ? 'Switch to light theme'
                    : 'Switch to dark theme',
                style: IconButton.styleFrom(
                  backgroundColor: colors.primaryContainer,
                  foregroundColor: colors.onPrimaryContainer,
                ),
                icon: Icon(
                  widget.isDarkMode
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Hero overview banner
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: AppTheme.brandGradient,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryBlue.withValues(alpha: 0.24),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.28),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.dashboard_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'INCIDENT DASHBOARD',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${(counts.resolutionRate * 100).round()}% done',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${counts.total}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                        letterSpacing: -1.0,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Text(
                        'Total Incidents',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${counts.pending} pending · ${counts.ongoing} ongoing · ${counts.resolved} resolved',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.86),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: widget.onOpenReports,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppTheme.primaryBlue,
                      ),
                      icon: const Icon(Icons.assessment_rounded, size: 18),
                      label: const Text('View Reports'),
                    ),
                    OutlinedButton.icon(
                      onPressed: widget.onOpenAdd,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.65),
                        ),
                      ),
                      icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                      label: const Text('Add Incident'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // Section header
          Row(
            children: [
              Text(
                'Incident Overview',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
              const Spacer(),
              Text(
                'Tap card to filter',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 2x2 Incident KPI Grid
          Row(
            children: [
              Expanded(
                child: IncidentStatCard(
                  label: 'Total',
                  count: counts.total,
                  subtitle: 'All incidents',
                  icon: Icons.assignment_rounded,
                  accentColor: IncidentPalette.total,
                  isSelected: _statusFilter == null,
                  onTap: () => setState(() => _statusFilter = null),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: IncidentStatCard(
                  label: 'Pending',
                  count: counts.pending,
                  subtitle: 'Awaiting review',
                  icon: Icons.schedule_rounded,
                  accentColor: IncidentPalette.pending,
                  isSelected: _statusFilter == IncidentStatus.pending,
                  onTap: () => _selectFilter(IncidentStatus.pending),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: IncidentStatCard(
                  label: 'Ongoing',
                  count: counts.ongoing,
                  subtitle: 'In progress',
                  icon: Icons.autorenew_rounded,
                  accentColor: IncidentPalette.ongoing,
                  isSelected: _statusFilter == IncidentStatus.ongoing,
                  onTap: () => _selectFilter(IncidentStatus.ongoing),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: IncidentStatCard(
                  label: 'Resolved',
                  count: counts.resolved,
                  subtitle: 'Completed cases',
                  icon: Icons.check_circle_rounded,
                  accentColor: IncidentPalette.resolved,
                  isSelected: _statusFilter == IncidentStatus.resolved,
                  onTap: () => _selectFilter(IncidentStatus.resolved),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Proportional status distribution bar
          IncidentDistributionBar(counts: counts),

          if (openCriticalCount > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: IncidentPalette.forSeverity(IncidentSeverity.critical)
                    .withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.18 : 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: IncidentPalette.forSeverity(IncidentSeverity.critical)
                      .withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.priority_high_rounded,
                    color: IncidentPalette.forSeverity(IncidentSeverity.critical),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '$openCriticalCount open Critical incident${openCriticalCount == 1 ? '' : 's'} require${openCriticalCount == 1 ? 's' : ''} immediate attention.',
                      style: textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: IncidentPalette.forSeverity(IncidentSeverity.critical),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 22),

          // Recent incidents list
          Row(
            children: [
              Text(
                _statusFilter == null
                    ? 'Recent Incidents'
                    : '${_statusFilter!.label} Incidents',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
              const Spacer(),
              if (_statusFilter != null)
                TextButton(
                  onPressed: () => setState(() => _statusFilter = null),
                  child: const Text('Show all'),
                ),
            ],
          ),
          const SizedBox(height: 8),

          if (filteredIncidents.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.inbox_rounded,
                      size: 36,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No incidents in this category',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...filteredIncidents.map(
              (incident) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _IncidentPreviewCard(
                  incident: incident,
                  timeLabel: _formatRelativeTime(incident.createdAt),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _IncidentPreviewCard extends StatelessWidget {
  const _IncidentPreviewCard({
    required this.incident,
    required this.timeLabel,
  });

  final Incident incident;
  final String timeLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final statusColor = IncidentPalette.forStatus(incident.status);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  incident.id,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.primary,
                    letterSpacing: 0.4,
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
              ],
            ),
            const SizedBox(height: 8),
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
                height: 1.35,
              ),
            ),
            IncidentPhotoStrip(photos: incident.photos),
            const SizedBox(height: 10),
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
                          : FontWeight.w400,
                    ),
                  ),
                ),
                IncidentSeverityBadge(severity: incident.severity),
                const SizedBox(width: 8),
                Text(
                  timeLabel,
                  style: textTheme.labelSmall?.copyWith(
                    color: statusColor.withValues(alpha: 0.9),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
