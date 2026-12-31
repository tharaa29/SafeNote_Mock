/// Lifecycle status for a tracked SafeNote incident.
enum IncidentStatus {
  pending('Pending'),
  ongoing('Ongoing'),
  resolved('Resolved');

  const IncidentStatus(this.label);

  final String label;

  static IncidentStatus fromName(String? value) {
    return IncidentStatus.values.firstWhere(
      (status) => status.name == value,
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
      };

  factory Incident.fromJson(Map<String, dynamic> json) {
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
    );
  }
}
