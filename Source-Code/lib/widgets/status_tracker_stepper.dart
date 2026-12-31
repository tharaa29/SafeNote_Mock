import 'package:material_ui/material_ui.dart';

import '../models/incident.dart';
import 'incident_status_widgets.dart';

/// Interactive 3-step horizontal tracker for Pending -> In Progress -> Resolved.
class StatusTrackerStepper extends StatelessWidget {
  const StatusTrackerStepper({
    super.key,
    required this.currentStatus,
    this.onStatusSelected,
  });

  final IncidentStatus currentStatus;
  final ValueChanged<IncidentStatus>? onStatusSelected;

  static const List<IncidentStatus> _steps = <IncidentStatus>[
    IncidentStatus.pending,
    IncidentStatus.ongoing,
    IncidentStatus.resolved,
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final currentIndex = _steps.indexOf(currentStatus);

    return Row(
      children: List.generate(_steps.length * 2 - 1, (index) {
        if (index.isOdd) {
          final stepBefore = index ~/ 2;
          final completed = stepBefore < currentIndex;
          final lineColor = completed
              ? IncidentPalette.forStatus(_steps[stepBefore + 1])
              : colors.outlineVariant;
          return Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              height: 3,
              margin: const EdgeInsets.only(bottom: 22),
              decoration: BoxDecoration(
                color: lineColor,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          );
        }

        final stepIndex = index ~/ 2;
        final status = _steps[stepIndex];
        final isReached = stepIndex <= currentIndex;
        final isCurrent = stepIndex == currentIndex;
        final accent = IncidentPalette.forStatus(status);

        return InkWell(
          onTap: onStatusSelected == null ? null : () => onStatusSelected!(status),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isReached
                        ? accent
                        : colors.surfaceContainerHighest.withValues(alpha: 0.6),
                    border: Border.all(
                      color: isCurrent
                          ? accent.withValues(alpha: 0.35)
                          : Colors.transparent,
                      width: isCurrent ? 4 : 0,
                    ),
                  ),
                  child: Icon(
                    IncidentPalette.iconForStatus(status),
                    size: 18,
                    color: isReached ? Colors.white : colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  status.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                    color: isCurrent
                        ? accent
                        : (isReached
                            ? colors.onSurface
                            : colors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}
