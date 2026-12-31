import 'package:material_ui/material_ui.dart';

import '../models/incident.dart';
import '../models/incident_category.dart';
import '../utils/date_time_utils.dart';
import '../widgets/category_badge.dart';
import '../widgets/incident_status_widgets.dart';
import '../widgets/photo_attachment_section.dart';

/// Displays all tracked SafeNote incidents with status, category, and severity filtering.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({
    super.key,
    required this.incidents,
    required this.onAddPressed,
  });

  final List<Incident> incidents;
  final VoidCallback onAddPressed;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  IncidentStatus? _selectedStatus;
  IncidentCategory? _selectedCategory;
  IncidentSeverity? _selectedSeverity;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final filtered = widget.incidents.where((incident) {
      final matchesStatus =
          _selectedStatus == null || incident.status == _selectedStatus;
      final matchesCategory = _selectedCategory == null ||
          IncidentCategory.fromLabel(incident.category) == _selectedCategory;
      final matchesSeverity =
          _selectedSeverity == null || incident.severity == _selectedSeverity;
      return matchesStatus && matchesCategory && matchesSeverity;
    }).toList();

    final hasFilters = _selectedStatus != null ||
        _selectedCategory != null ||
        _selectedSeverity != null;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Reports'),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_rounded,
                  size: 11,
                  color: colors.primary,
                ),
                const SizedBox(width: 4),
                Text(
                  'Encrypted local database',
                  style: textTheme.labelSmall?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (hasFilters)
            TextButton(
              onPressed: () => setState(() {
                _selectedStatus = null;
                _selectedCategory = null;
                _selectedSeverity = null;
              }),
              child: const Text('Reset'),
            ),
          IconButton(
            onPressed: widget.onAddPressed,
            tooltip: 'Add incident',
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          // Status filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: Row(
              children: [
                _FilterPill(
                  label: 'All (${widget.incidents.length})',
                  selected: _selectedStatus == null,
                  onTap: () => setState(() => _selectedStatus = null),
                ),
                const SizedBox(width: 8),
                ...IncidentStatus.values.map((status) {
                  final count =
                      widget.incidents.where((i) => i.status == status).length;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _FilterPill(
                      label: '${status.label} ($count)',
                      selected: _selectedStatus == status,
                      color: IncidentPalette.forStatus(status),
                      onTap: () => setState(() => _selectedStatus = status),
                    ),
                  );
                }),
              ],
            ),
          ),
          // Category filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            child: Row(
              children: [
                _FilterPill(
                  label: 'All Categories',
                  selected: _selectedCategory == null,
                  onTap: () => setState(() => _selectedCategory = null),
                ),
                const SizedBox(width: 8),
                ...IncidentCategory.values.map((category) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _FilterPill(
                      label: category.label,
                      icon: category.icon,
                      selected: _selectedCategory == category,
                      color: category.color,
                      onTap: () => setState(() {
                        _selectedCategory =
                            _selectedCategory == category ? null : category;
                      }),
                    ),
                  );
                }),
              ],
            ),
          ),
          // Severity priority filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Row(
              children: [
                _FilterPill(
                  label: 'All Priorities',
                  selected: _selectedSeverity == null,
                  onTap: () => setState(() => _selectedSeverity = null),
                ),
                const SizedBox(width: 8),
                ...IncidentSeverity.values.map((severity) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _FilterPill(
                      label: severity.label,
                      icon: IncidentPalette.iconForSeverity(severity),
                      selected: _selectedSeverity == severity,
                      color: IncidentPalette.forSeverity(severity),
                      onTap: () => setState(() {
                        _selectedSeverity =
                            _selectedSeverity == severity ? null : severity;
                      }),
                    ),
                  );
                }),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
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
                              Icon(
                                Icons.assessment_outlined,
                                size: 42,
                                color: colors.primary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No matching reports',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: colors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                hasFilters
                                    ? 'Try clearing filters or log a new incident report.'
                                    : 'Tap Add to log a new incident report.',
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
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final incident = filtered[index];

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
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: CategoryBadge(
                                        categoryLabel: incident.category,
                                      ),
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
                                  IncidentSeverityBadge(
                                    severity: incident.severity,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Icon(
                                    Icons.schedule_rounded,
                                    size: 13,
                                    color: colors.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    DateTimeUtils.formatDateTime(
                                      incident.occurredAt ?? incident.createdAt,
                                    ),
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
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final activeColor = color ?? colors.primary;

    return FilterChip(
      avatar: icon != null
          ? Icon(
              icon,
              size: 15,
              color: selected ? activeColor : colors.onSurfaceVariant,
            )
          : null,
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: activeColor.withValues(alpha: 0.16),
      side: BorderSide(
        color: selected ? activeColor : colors.outlineVariant,
      ),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        color: selected ? activeColor : colors.onSurfaceVariant,
      ),
    );
  }
}
