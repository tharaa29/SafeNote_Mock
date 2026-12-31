import '../models/incident.dart';
import 'incident_database.dart';

/// Aggregated dashboard counts for incidents.
class IncidentCounts {
  const IncidentCounts({
    required this.total,
    required this.pending,
    required this.ongoing,
    required this.resolved,
  });

  final int total;
  final int pending;
  final int ongoing;
  final int resolved;

  double get resolutionRate => total == 0 ? 0 : (resolved / total);

  factory IncidentCounts.fromList(List<Incident> incidents) {
    var pending = 0;
    var ongoing = 0;
    var resolved = 0;
    for (final item in incidents) {
      switch (item.status) {
        case IncidentStatus.pending:
          pending++;
        case IncidentStatus.ongoing:
          ongoing++;
        case IncidentStatus.resolved:
          resolved++;
      }
    }
    return IncidentCounts(
      total: incidents.length,
      pending: pending,
      ongoing: ongoing,
      resolved: resolved,
    );
  }
}

/// High-level service backed by the encrypted local [IncidentDatabase].
abstract final class IncidentService {
  static const String storageKey = 'safenote_incidents_db_v2';

  /// Sample incidents seeded on first launch so the dashboard is immediately useful.
  static List<Incident> defaultIncidents() {
    final now = DateTime.now();
    return <Incident>[
      Incident(
        id: 'INC-101',
        title: 'Suspicious login attempt flagged',
        description: 'Unrecognized browser attempt recorded on shared workstation.',
        category: 'Security',
        location: 'Lab Block B',
        status: IncidentStatus.pending,
        severity: IncidentSeverity.critical,
        createdAt: now.subtract(const Duration(minutes: 42)),
      ),
      Incident(
        id: 'INC-102',
        title: 'Lobby access badge reader delay',
        description: 'Badge verification taking longer than 8 seconds during peak entry.',
        category: 'Access',
        location: 'Main Entrance',
        status: IncidentStatus.ongoing,
        severity: IncidentSeverity.medium,
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      Incident(
        id: 'INC-103',
        title: 'Minor slip near west stairwell',
        description: 'Reported minor water leak near floor 2 stairs; caution sign placed.',
        category: 'Accident',
        location: 'West Wing · F2',
        status: IncidentStatus.resolved,
        severity: IncidentSeverity.medium,
        createdAt: now.subtract(const Duration(hours: 7)),
        updatedAt: now.subtract(const Duration(hours: 5)),
      ),
      Incident(
        id: 'INC-104',
        title: 'Unsecured storage cabinet report',
        description: 'Equipment cabinet latch found unlocked after evening check.',
        category: 'Workplace',
        location: 'Room 204',
        status: IncidentStatus.pending,
        severity: IncidentSeverity.low,
        createdAt: now.subtract(const Duration(hours: 11)),
      ),
      Incident(
        id: 'INC-105',
        title: 'Backup server alert under review',
        description: 'Disk space threshold crossed 85%; archive cleanup in progress.',
        category: 'Technical',
        location: 'Server Room',
        status: IncidentStatus.ongoing,
        severity: IncidentSeverity.high,
        createdAt: now.subtract(const Duration(days: 1, hours: 2)),
      ),
      Incident(
        id: 'INC-106',
        title: 'Emergency exit light replaced',
        description: 'Dim exit sign bulb on corridor C swapped and verified functional.',
        category: 'Safety',
        location: 'Corridor C',
        status: IncidentStatus.resolved,
        severity: IncidentSeverity.low,
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(days: 1, hours: 18)),
      ),
    ];
  }

  static Future<List<Incident>> loadIncidents() async {
    try {
      final stored = await IncidentDatabase.readAll();
      if (stored == null) {
        final seeded = defaultIncidents();
        await IncidentDatabase.writeAll(seeded);
        return seeded;
      }
      return stored;
    } catch (_) {
      return defaultIncidents();
    }
  }

  static Future<void> saveIncidents(List<Incident> incidents) async {
    try {
      await IncidentDatabase.writeAll(incidents);
    } catch (_) {
      // Ignore storage errors so UI remains responsive.
    }
  }

  static Future<List<Incident>> addIncident(Incident incident) async {
    return IncidentDatabase.insert(incident);
  }

  static Future<List<Incident>> updateIncident(Incident incident) async {
    return IncidentDatabase.update(incident);
  }

  static Future<List<Incident>> deleteIncident(String id) async {
    return IncidentDatabase.deleteById(id);
  }

  static Future<DatabaseStatus> getDatabaseStatus() async {
    return IncidentDatabase.getStatus();
  }
}
