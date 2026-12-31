import '../models/incident.dart';

/// Multi-field, case-insensitive keyword search helper for [Incident] lists.
abstract final class IncidentSearch {
  /// Returns `true` when every whitespace-separated keyword in [query] matches
  /// at least one searchable field of [incident].
  static bool matches(Incident incident, String query) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return true;

    final keywords = trimmed
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty)
        .toList();

    final haystack = <String>[
      incident.id,
      incident.title,
      incident.description,
      incident.category,
      incident.location,
      incident.status.label,
      incident.severity.label,
      incident.displayReporter,
      incident.evidenceNote,
    ].join(' ').toLowerCase();

    return keywords.every(haystack.contains);
  }

  /// Filters [incidents] to only those matching [query].
  static List<Incident> filter(List<Incident> incidents, String query) {
    if (query.trim().isEmpty) return incidents;
    return incidents.where((incident) => matches(incident, query)).toList();
  }
}
