import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

/// Photo attached to an [Incident], stored as base64 bytes for offline,
/// cross-platform rendering on both Android and Web (no dart:io dependency).
class IncidentPhoto {
  const IncidentPhoto({
    required this.name,
    required this.base64Data,
  });

  static const int _maxCacheEntries = 24;
  static final LinkedHashMap<String, Uint8List> _decodedCache =
      LinkedHashMap<String, Uint8List>();

  final String name;
  final String base64Data;

  /// Decodes the base64 payload with a small LRU cache so scrolling and
  /// rebuilds reuse the same [Uint8List] buffer and hit Flutter's image cache.
  /// Returns an empty [Uint8List] if the data is malformed.
  Uint8List decodeBytes() {
    final cached = _decodedCache.remove(base64Data);
    if (cached != null) {
      _decodedCache[base64Data] = cached;
      return cached;
    }
    Uint8List decoded;
    try {
      decoded = base64Decode(base64Data);
    } on FormatException {
      return Uint8List(0);
    }
    _decodedCache[base64Data] = decoded;
    if (_decodedCache.length > _maxCacheEntries) {
      _decodedCache.remove(_decodedCache.keys.first);
    }
    return decoded;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name,
        'base64Data': base64Data,
      };

  factory IncidentPhoto.fromJson(Map<String, dynamic> json) {
    return IncidentPhoto(
      name: json['name'] as String? ?? 'incident_photo.jpg',
      base64Data: json['base64Data'] as String? ?? '',
    );
  }
}

/// Audit entry recording a status transition on an [Incident].
class StatusChange {
  const StatusChange({
    required this.status,
    required this.changedAt,
    this.note = '',
  });

  final IncidentStatus status;
  final DateTime changedAt;
  final String note;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'status': status.name,
        'changedAt': changedAt.toIso8601String(),
        if (note.isNotEmpty) 'note': note,
      };

  factory StatusChange.fromJson(Map<String, dynamic> json) {
    return StatusChange(
      status: IncidentStatus.fromName(json['status'] as String?),
      changedAt: DateTime.tryParse(json['changedAt'] as String? ?? '') ?? DateTime.now(),
      note: json['note'] as String? ?? '',
    );
  }
}

/// Lifecycle status for a tracked SafeNote incident.
enum IncidentStatus {
  pending('Pending'),
  ongoing('In Progress'),
  resolved('Resolved');

  const IncidentStatus(this.label);

  final String label;

  static IncidentStatus fromName(String? value) {
    final normalized = value?.trim().toLowerCase() ?? '';
    if (normalized == 'in progress' ||
        normalized == 'inprogress' ||
        normalized == 'in_progress' ||
        normalized == 'ongoing') {
      return IncidentStatus.ongoing;
    }
    return IncidentStatus.values.firstWhere(
      (status) =>
          status.name.toLowerCase() == normalized ||
          status.label.toLowerCase() == normalized,
      orElse: () => IncidentStatus.pending,
    );
  }
}

/// Priority/severity level for an incident.
enum IncidentSeverity {
  low('Low'),
  medium('Medium'),
  high('High'),
  critical('Critical');

  const IncidentSeverity(this.label);

  final String label;

  static IncidentSeverity fromName(String? value) {
    return IncidentSeverity.values.firstWhere(
      (severity) => severity.name == value,
      orElse: () => IncidentSeverity.medium,
    );
  }
}

/// Data model representing a safety or security incident note.
class Incident {
  const Incident({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.location,
    required this.status,
    required this.severity,
    required this.createdAt,
    this.updatedAt,
    this.occurredAt,
    this.reportedBy = '',
    this.contactPhone = '',
    this.isAnonymous = false,
    this.evidenceNote = '',
    this.photos = const <IncidentPhoto>[],
    this.latitude,
    this.longitude,
    this.statusHistory = const <StatusChange>[],
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final String location;
  final IncidentStatus status;
  final IncidentSeverity severity;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? occurredAt;
  final String reportedBy;
  final String contactPhone;
  final bool isAnonymous;
  final String evidenceNote;
  final List<IncidentPhoto> photos;
  final double? latitude;
  final double? longitude;
  final List<StatusChange> statusHistory;

  bool get hasCoordinates => latitude != null && longitude != null;

  String get formattedCoordinates => hasCoordinates
      ? '${latitude!.toStringAsFixed(5)}, ${longitude!.toStringAsFixed(5)}'
      : '';

  String get displayReporter {
    if (isAnonymous) return 'Anonymous';
    final trimmed = reportedBy.trim();
    return trimmed.isNotEmpty ? trimmed : 'SafeNote User';
  }

  Incident copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    String? location,
    IncidentStatus? status,
    IncidentSeverity? severity,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? occurredAt,
    String? reportedBy,
    String? contactPhone,
    bool? isAnonymous,
    String? evidenceNote,
    List<IncidentPhoto>? photos,
    double? latitude,
    double? longitude,
    List<StatusChange>? statusHistory,
  }) {
    return Incident(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      location: location ?? this.location,
      status: status ?? this.status,
      severity: severity ?? this.severity,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      occurredAt: occurredAt ?? this.occurredAt,
      reportedBy: reportedBy ?? this.reportedBy,
      contactPhone: contactPhone ?? this.contactPhone,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      evidenceNote: evidenceNote ?? this.evidenceNote,
      photos: photos ?? this.photos,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      statusHistory: statusHistory ?? this.statusHistory,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'description': description,
        'category': category,
        'location': location,
        'status': status.name,
        'severity': severity.name,
        'createdAt': createdAt.toIso8601String(),
        if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
        if (occurredAt != null) 'occurredAt': occurredAt!.toIso8601String(),
        'reportedBy': reportedBy,
        'contactPhone': contactPhone,
        'isAnonymous': isAnonymous,
        'evidenceNote': evidenceNote,
        if (photos.isNotEmpty) 'photos': photos.map((p) => p.toJson()).toList(),
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        if (statusHistory.isNotEmpty)
          'statusHistory': statusHistory.map((h) => h.toJson()).toList(),
      };

  factory Incident.fromJson(Map<String, dynamic> json) {
    final rawPhotos = json['photos'] as List<dynamic>?;
    final rawHistory = json['statusHistory'] as List<dynamic>?;
    return Incident(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? 'General',
      location: json['location'] as String? ?? '',
      status: IncidentStatus.fromName(json['status'] as String?),
      severity: IncidentSeverity.fromName(json['severity'] as String?),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
      occurredAt: json['occurredAt'] != null
          ? DateTime.tryParse(json['occurredAt'] as String)
          : null,
      reportedBy: json['reportedBy'] as String? ?? '',
      contactPhone: json['contactPhone'] as String? ?? '',
      isAnonymous: json['isAnonymous'] as bool? ?? false,
      evidenceNote: json['evidenceNote'] as String? ?? '',
      photos: rawPhotos == null
          ? const <IncidentPhoto>[]
          : rawPhotos
              .whereType<Map<String, dynamic>>()
              .map(IncidentPhoto.fromJson)
              .where((p) => p.base64Data.isNotEmpty)
              .toList(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      statusHistory: rawHistory == null
          ? const <StatusChange>[]
          : rawHistory
              .whereType<Map<String, dynamic>>()
              .map(StatusChange.fromJson)
              .toList(),
    );
  }
}
