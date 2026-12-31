import 'package:material_ui/material_ui.dart';

import '../utils/date_time_utils.dart';
import 'incident.dart';
import 'incident_category.dart';

/// Quick date-window presets for filtering incidents.
enum DateFilterPreset {
  all('Anytime'),
  today('Today'),
  last7Days('Last 7 days'),
  last30Days('Last 30 days'),
  custom('Custom range');

  const DateFilterPreset(this.label);

  final String label;
}

/// Combined filter criteria covering category, date, severity, and status.
class IncidentFilterCriteria {
  const IncidentFilterCriteria({
    this.status,
    this.category,
    this.severity,
    this.datePreset = DateFilterPreset.all,
    this.customRange,
  });

  static const IncidentFilterCriteria empty = IncidentFilterCriteria();

  final IncidentStatus? status;
  final IncidentCategory? category;
  final IncidentSeverity? severity;
  final DateFilterPreset datePreset;
  final DateTimeRange? customRange;

  int get activeCount {
    var count = 0;
    if (status != null) count++;
    if (category != null) count++;
    if (severity != null) count++;
    if (datePreset != DateFilterPreset.all) count++;
    return count;
  }

  bool get hasActiveFilters => activeCount > 0;

  String get dateLabel {
    if (datePreset == DateFilterPreset.custom && customRange != null) {
      return '${DateTimeUtils.formatDate(customRange!.start)} – '
          '${DateTimeUtils.formatDate(customRange!.end)}';
    }
    return datePreset.label;
  }

  bool matchesDate(Incident incident, {DateTime? now}) {
    if (datePreset == DateFilterPreset.all) return true;
    final ref = now ?? DateTime.now();
    final startOfToday = DateTime(ref.year, ref.month, ref.day);
    final ts = incident.occurredAt ?? incident.createdAt;
    final incidentDay = DateTime(ts.year, ts.month, ts.day);

    return switch (datePreset) {
      DateFilterPreset.all => true,
      DateFilterPreset.today => incidentDay == startOfToday,
      DateFilterPreset.last7Days =>
        !incidentDay.isBefore(startOfToday.subtract(const Duration(days: 6))),
      DateFilterPreset.last30Days =>
        !incidentDay.isBefore(startOfToday.subtract(const Duration(days: 29))),
      DateFilterPreset.custom => customRange == null ||
          (!incidentDay.isBefore(DateTime(
                customRange!.start.year,
                customRange!.start.month,
                customRange!.start.day,
              )) &&
              !incidentDay.isAfter(DateTime(
                customRange!.end.year,
                customRange!.end.month,
                customRange!.end.day,
              ))),
    };
  }

  bool matches(Incident incident, {DateTime? now}) {
    if (status != null && incident.status != status) return false;
    if (category != null &&
        IncidentCategory.fromLabel(incident.category) != category) {
      return false;
    }
    if (severity != null && incident.severity != severity) return false;
    return matchesDate(incident, now: now);
  }

  IncidentFilterCriteria copyWith({
    IncidentStatus? status,
    bool clearStatus = false,
    IncidentCategory? category,
    bool clearCategory = false,
    IncidentSeverity? severity,
    bool clearSeverity = false,
    DateFilterPreset? datePreset,
    DateTimeRange? customRange,
    bool clearCustomRange = false,
  }) {
    return IncidentFilterCriteria(
      status: clearStatus ? null : (status ?? this.status),
      category: clearCategory ? null : (category ?? this.category),
      severity: clearSeverity ? null : (severity ?? this.severity),
      datePreset: datePreset ?? this.datePreset,
      customRange: clearCustomRange ? null : (customRange ?? this.customRange),
    );
  }
}
