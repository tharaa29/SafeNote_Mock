import 'package:material_ui/material_ui.dart';

import '../models/incident.dart';
import '../models/incident_filter.dart';
import '../services/pdf_report_service.dart';
import '../utils/incident_search.dart';
import '../widgets/incident_card.dart';
import '../widgets/incident_filter_sheet.dart';
import '../widgets/incident_search_bar.dart';
import '../widgets/incident_status_widgets.dart';
import '../widgets/pdf_export_sheet.dart';
import 'analytics_screen.dart';
import 'incident_details_screen.dart';

enum _IncidentSort {
  newest('Newest'),
  oldest('Oldest'),
  priority('Priority');

  const _IncidentSort(this.label);
  final String label;
}

/// Displays all submitted SafeNote incident reports in organized cards
/// with keyword search, category/date/severity/status filters, and sorting.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({
    super.key,
    required this.incidents,
    required this.onAddPressed,
    this.onUpdateIncident,
    this.onDeleteIncident,
  });

  final List<Incident> incidents;
  final VoidCallback onAddPressed;
  final ValueChanged<Incident>? onUpdateIncident;
  final ValueChanged<String>? onDeleteIncident;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  IncidentFilterCriteria _filters = IncidentFilterCriteria.empty;
  _IncidentSort _sort = _IncidentSort.newest;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _searchQuery = '');
  }

  void _resetAll() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _filters = IncidentFilterCriteria.empty;
    });
  }

  Future<void> _openFilterSheet() async {
    final result = await showIncidentFilterSheet(
      context,
      initialCriteria: _filters,
    );
    if (result != null && mounted) {
      setState(() => _filters = result);
    }
  }

  int _severityRank(IncidentSeverity severity) => switch (severity) {
        IncidentSeverity.critical => 4,
        IncidentSeverity.high => 3,
        IncidentSeverity.medium => 2,
        IncidentSeverity.low => 1,
      };

  List<Incident> _filteredAndSorted() {
    final list = widget.incidents.where((incident) {
      return IncidentSearch.matches(incident, _searchQuery) &&
          _filters.matches(incident);
    }).toList();

    switch (_sort) {
      case _IncidentSort.newest:
        list.sort((a, b) => (b.occurredAt ?? b.createdAt)
            .compareTo(a.occurredAt ?? a.createdAt));
      case _IncidentSort.oldest:
        list.sort((a, b) => (a.occurredAt ?? a.createdAt)
            .compareTo(b.occurredAt ?? b.createdAt));
      case _IncidentSort.priority:
        list.sort((a, b) {
          final bySeverity =
              _severityRank(b.severity).compareTo(_severityRank(a.severity));
          if (bySeverity != 0) return bySeverity;
          return (b.occurredAt ?? b.createdAt)
              .compareTo(a.occurredAt ?? a.createdAt);
        });
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final filtered = _filteredAndSorted();
    final hasAnyFilter = _searchQuery.trim().isNotEmpty || _filters.hasActiveFilters;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Reports'),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_rounded, size: 11, color: colors.primary),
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
          if (hasAnyFilter)
            TextButton(
              onPressed: _resetAll,
              child: const Text('Reset'),
            ),
          IconButton(
            onPressed: () {
              final doc = PdfReportService.generateSummaryPdf(filtered);
              showPdfExportSheet(context, document: doc);
            },
            tooltip: 'Export summary PDF',
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
          IconButton(
            onPressed: () => openAnalyticsScreen(
              context,
              incidents: widget.incidents,
            ),
            tooltip: 'Analytics',
            icon: const Icon(Icons.bar_chart_rounded),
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
          // Search bar + Filters button
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
            child: Row(
              children: [
                Expanded(
                  child: IncidentSearchBar(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    onClear: _clearSearch,
                  ),
                ),
                const SizedBox(width: 10),
                Badge(
                  isLabelVisible: _filters.activeCount > 0,
                  label: Text('${_filters.activeCount}'),
                  child: OutlinedButton.icon(
                    onPressed: _openFilterSheet,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      backgroundColor: _filters.hasActiveFilters
                          ? colors.primaryContainer.withValues(alpha: 0.6)
                          : null,
                    ),
                    icon: const Icon(Icons.tune_rounded, size: 18),
                    label: const Text('Filters'),
                  ),
                ),
              ],
            ),
          ),

          // Quick status filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
            child: Row(
              children: [
                _FilterPill(
                  label: 'All (${widget.incidents.length})',
                  selected: _filters.status == null,
                  onTap: () => setState(
                    () => _filters = _filters.copyWith(clearStatus: true),
                  ),
                ),
                const SizedBox(width: 8),
                ...IncidentStatus.values.map((status) {
                  final count =
                      widget.incidents.where((i) => i.status == status).length;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _FilterPill(
                      label: '${status.label} ($count)',
                      selected: _filters.status == status,
                      color: IncidentPalette.forStatus(status),
                      onTap: () => setState(
                        () => _filters = _filters.copyWith(
                          status: status,
                          clearStatus: _filters.status == status,
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),

          // Removable chips for active Category / Severity / Date filters
          if (_filters.category != null ||
              _filters.severity != null ||
              _filters.datePreset != DateFilterPreset.all)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
              child: Row(
                children: [
                  if (_filters.category != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InputChip(
                        avatar: Icon(
                          _filters.category!.icon,
                          size: 15,
                          color: _filters.category!.color,
                        ),
                        label: Text(_filters.category!.label),
                        onDeleted: () => setState(
                          () => _filters = _filters.copyWith(clearCategory: true),
                        ),
                      ),
                    ),
                  if (_filters.severity != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InputChip(
                        avatar: Icon(
                          IncidentPalette.iconForSeverity(_filters.severity!),
                          size: 15,
                          color: IncidentPalette.forSeverity(_filters.severity!),
                        ),
                        label: Text(_filters.severity!.label),
                        onDeleted: () => setState(
                          () => _filters = _filters.copyWith(clearSeverity: true),
                        ),
                      ),
                    ),
                  if (_filters.datePreset != DateFilterPreset.all)
                    InputChip(
                      avatar: Icon(
                        Icons.date_range_rounded,
                        size: 15,
                        color: colors.primary,
                      ),
                      label: Text(_filters.dateLabel),
                      onDeleted: () => setState(
                        () => _filters = _filters.copyWith(
                          datePreset: DateFilterPreset.all,
                          clearCustomRange: true,
                        ),
                      ),
                    ),
                ],
              ),
            ),

          // Count & sort bar
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 6),
            child: Row(
              children: [
                Text(
                  'Showing ${filtered.length} of ${widget.incidents.length} report${widget.incidents.length == 1 ? '' : 's'}',
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                PopupMenuButton<_IncidentSort>(
                  initialValue: _sort,
                  onSelected: (value) => setState(() => _sort = value),
                  itemBuilder: (context) => _IncidentSort.values
                      .map(
                        (option) => PopupMenuItem<_IncidentSort>(
                          value: option,
                          child: Text(option.label),
                        ),
                      )
                      .toList(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.sort_rounded, size: 17, color: colors.primary),
                        const SizedBox(width: 4),
                        Text(
                          _sort.label,
                          style: textTheme.labelMedium?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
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
                                _searchQuery.trim().isNotEmpty
                                    ? 'No reports match "${_searchQuery.trim()}"'
                                    : (hasAnyFilter
                                        ? 'Try clearing filters or log a new incident report.'
                                        : 'Tap Add to log a new incident report.'),
                                textAlign: TextAlign.center,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              if (hasAnyFilter) ...[
                                const SizedBox(height: 14),
                                OutlinedButton.icon(
                                  onPressed: _resetAll,
                                  icon: const Icon(Icons.refresh_rounded, size: 17),
                                  label: const Text('Clear search & filters'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final incident = filtered[index];
                      return IncidentCard(
                        incident: incident,
                        onTap: () => openIncidentDetails(
                          context,
                          incident: incident,
                          onUpdateIncident: widget.onUpdateIncident,
                          onDeleteIncident: widget.onDeleteIncident,
                        ),
                        onEdit: widget.onUpdateIncident == null
                            ? null
                            : () => openEditIncident(
                                  context,
                                  incident: incident,
                                  onUpdateIncident: widget.onUpdateIncident!,
                                ),
                        onDelete: widget.onDeleteIncident == null
                            ? null
                            : () async {
                                final confirmed = await confirmDeleteIncident(
                                  context,
                                  incident: incident,
                                );
                                if (confirmed && mounted) {
                                  widget.onDeleteIncident!(incident.id);
                                }
                              },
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
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final activeColor = color ?? colors.primary;

    return FilterChip(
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
