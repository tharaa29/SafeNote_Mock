import 'package:material_ui/material_ui.dart';

import '../models/incident_category.dart';

/// Compact tinted pill displaying an incident's category icon and label.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({
    super.key,
    required this.categoryLabel,
  });

  final String categoryLabel;

  @override
  Widget build(BuildContext context) {
    final category = IncidentCategory.fromLabel(categoryLabel);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final label = categoryLabel.trim().isNotEmpty ? categoryLabel.trim() : category.label;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: category.color.withValues(alpha: isDark ? 0.22 : 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(category.icon, size: 12, color: category.color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: category.color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
