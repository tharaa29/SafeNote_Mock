import 'package:material_ui/material_ui.dart';

/// Standard incident categories for SafeNote with consistent icons and accent colors.
enum IncidentCategory {
  accident('Accident', Icons.car_crash_rounded, Color(0xFFEA580C)),
  security('Security', Icons.shield_rounded, Color(0xFF1565C0)),
  technical('Technical', Icons.build_circle_rounded, Color(0xFF0284C7)),
  workplace('Workplace', Icons.business_center_rounded, Color(0xFF7C3AED)),
  safety('Safety', Icons.health_and_safety_rounded, Color(0xFF16A34A)),
  access('Access', Icons.key_rounded, Color(0xFF0891B2)),
  compliance('Compliance', Icons.fact_check_rounded, Color(0xFF4F46E5)),
  other('Other', Icons.category_rounded, Color(0xFF64748B));

  const IncidentCategory(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  /// Resolves a stored category string (including legacy aliases) into an [IncidentCategory].
  static IncidentCategory fromLabel(String? value) {
    final normalized = value?.trim().toLowerCase() ?? '';
    if (normalized.isEmpty) return IncidentCategory.other;
    if (normalized == 'it ops' || normalized == 'tech') return IncidentCategory.technical;
    if (normalized == 'general') return IncidentCategory.other;
    return IncidentCategory.values.firstWhere(
      (cat) => cat.label.toLowerCase() == normalized || cat.name == normalized,
      orElse: () => IncidentCategory.other,
    );
  }
}
