import 'package:material_ui/material_ui.dart';

import '../models/incident.dart';
import '../models/incident_category.dart';
import '../models/incident_filter.dart';
import '../utils/date_time_utils.dart';
import 'incident_status_widgets.dart';

/// Opens a modal bottom sheet allowing users to filter incidents by
/// category, date range, severity, and status.
Future<IncidentFilterCriteria?> showIncidentFilterSheet(
  BuildContext context, {
  required IncidentFilterCriteria initialCriteria,
}) {
  return showModalBottomSheet<IncidentFilterCriteria>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _IncidentFilterSheet(initialCriteria: initialCriteria),
  );
}

class _IncidentFilterSheet extends StatefulWidget {
  const _IncidentFilterSheet({required this.initialCriteria});

  final IncidentFilterCriteria initialCriteria;

  @override
  State<_IncidentFilterSheet> createState() => _IncidentFilterSheetState();
}

class _IncidentFilterSheetState extends State<_IncidentFilterSheet> {
  late IncidentFilterCriteria _criteria;

  @override
  void initState() {
    super.initState();
    _criteria = widget.initialCriteria;
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      initialDateRange: _criteria.customRange ??
          DateTimeRange(
            start: now.subtract(const Duration(days: 7)),
            end: now,
          ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _criteria = _criteria.copyWith(
        datePreset: DateFilterPreset.custom,
        customRange: picked,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 2, 14, 8),
              child: Row(
                children: [
                  Icon(Icons.filter_list_rounded, color: colors.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Filter Incidents',
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colors.onSurface,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => setState(
                      () => _criteria = IncidentFilterCriteria.empty,
                    ),
                    child: const Text('Reset All'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Scrollable filter groups
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Status
                    _SectionTitle(label: 'Status'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _SheetChoice(
                          label: 'All',
                          selected: _criteria.status == null,
                          onTap: () => setState(
                            () => _criteria = _criteria.copyWith(clearStatus: true),
                          ),
                        ),
                        ...IncidentStatus.values.map((status) {
                          return _SheetChoice(
                            label: status.label,
                            icon: IncidentPalette.iconForStatus(status),
                            color: IncidentPalette.forStatus(status),
                            selected: _criteria.status == status,
                            onTap: () => setState(
                              () => _criteria = _criteria.copyWith(
                                status: status,
                                clearStatus: _criteria.status == status,
                              ),
                            ),
                          );
                        }),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Category
                    _SectionTitle(label: 'Category'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _SheetChoice(
                          label: 'All',
                          selected: _criteria.category == null,
                          onTap: () => setState(
                            () => _criteria = _criteria.copyWith(clearCategory: true),
                          ),
                        ),
                        ...IncidentCategory.values.map((category) {
                          return _SheetChoice(
                            label: category.label,
                            icon: category.icon,
                            color: category.color,
                            selected: _criteria.category == category,
                            onTap: () => setState(
                              () => _criteria = _criteria.copyWith(
                                category: category,
                                clearCategory: _criteria.category == category,
                              ),
                            ),
                          );
                        }),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Severity
                    _SectionTitle(label: 'Severity / Priority'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _SheetChoice(
                          label: 'All',
                          selected: _criteria.severity == null,
                          onTap: () => setState(
                            () => _criteria = _criteria.copyWith(clearSeverity: true),
                          ),
                        ),
                        ...IncidentSeverity.values.map((severity) {
                          return _SheetChoice(
                            label: severity.label,
                            icon: IncidentPalette.iconForSeverity(severity),
                            color: IncidentPalette.forSeverity(severity),
                            selected: _criteria.severity == severity,
                            onTap: () => setState(
                              () => _criteria = _criteria.copyWith(
                                severity: severity,
                                clearSeverity: _criteria.severity == severity,
                              ),
                            ),
                          );
                        }),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Date Range
                    _SectionTitle(label: 'Date'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: DateFilterPreset.values.map((preset) {
                        final isCustom = preset == DateFilterPreset.custom;
                        final selected = _criteria.datePreset == preset;
                        return _SheetChoice(
                          label: isCustom && _criteria.customRange != null
                              ? '${DateTimeUtils.formatDate(_criteria.customRange!.start)} – '
                                  '${DateTimeUtils.formatDate(_criteria.customRange!.end)}'
                              : preset.label,
                          icon: isCustom ? Icons.date_range_rounded : null,
                          selected: selected,
                          onTap: () {
                            if (isCustom) {
                              _pickCustomRange();
                            } else {
                              setState(
                                () => _criteria = _criteria.copyWith(
                                  datePreset: preset,
                                  clearCustomRange: true,
                                ),
                              );
                            }
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),

            // Footer Apply button
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop(_criteria),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                  icon: const Icon(Icons.check_rounded, size: 19),
                  label: Text(
                    _criteria.activeCount > 0
                        ? 'Apply Filters (${_criteria.activeCount})'
                        : 'Apply Filters',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.onSurface,
          ),
    );
  }
}

class _SheetChoice extends StatelessWidget {
  const _SheetChoice({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final activeColor = color ?? colors.primary;

    return ChoiceChip(
      avatar: icon != null
          ? Icon(
              icon,
              size: 15,
              color: selected ? activeColor : colors.onSurfaceVariant,
            )
          : null,
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: activeColor.withValues(alpha: 0.16),
      side: BorderSide(
        color: selected ? activeColor : colors.outlineVariant,
        width: selected ? 1.4 : 1,
      ),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        color: selected ? activeColor : colors.onSurface,
      ),
      onSelected: (_) => onTap(),
    );
  }
}
