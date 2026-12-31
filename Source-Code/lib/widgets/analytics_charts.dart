import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/incident.dart';
import '../models/incident_category.dart';
import '../services/incident_service.dart';
import '../theme/app_theme.dart';
import 'incident_status_widgets.dart';

/// Donut chart displaying Pending, In Progress, and Resolved proportions.
class StatusDonutChart extends StatelessWidget {
  const StatusDonutChart({
    super.key,
    required this.counts,
  });

  final IncidentCounts counts;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final ratePercent = (counts.resolutionRate * 100).round();

    return Row(
      children: [
        SizedBox(
          width: 144,
          height: 144,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size.square(144),
                painter: _DonutPainter(
                  pending: counts.pending,
                  ongoing: counts.ongoing,
                  resolved: counts.resolved,
                  trackColor: colors.outlineVariant.withValues(alpha: 0.45),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$ratePercent%',
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colors.onSurface,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Resolved',
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ChartLegendRow(
                color: IncidentPalette.pending,
                label: 'Pending',
                count: counts.pending,
                total: counts.total,
              ),
              const SizedBox(height: 10),
              _ChartLegendRow(
                color: IncidentPalette.ongoing,
                label: 'In Progress',
                count: counts.ongoing,
                total: counts.total,
              ),
              const SizedBox(height: 10),
              _ChartLegendRow(
                color: IncidentPalette.resolved,
                label: 'Resolved',
                count: counts.resolved,
                total: counts.total,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ChartLegendRow extends StatelessWidget {
  const _ChartLegendRow({
    required this.color,
    required this.label,
    required this.count,
    required this.total,
  });

  final Color color;
  final String label;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final pct = total == 0 ? 0 : ((count / total) * 100).round();

    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colors.onSurface,
            ),
          ),
        ),
        Text(
          '$count',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: colors.onSurface,
          ),
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 34,
          child: Text(
            '$pct%',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.pending,
    required this.ongoing,
    required this.resolved,
    required this.trackColor,
  });

  final int pending;
  final int ongoing;
  final int resolved;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 18.0;
    final rect = Offset(strokeWidth / 2, strokeWidth / 2) &
        Size(size.width - strokeWidth, size.height - strokeWidth);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawArc(rect, 0, math.pi * 2, false, trackPaint);

    final total = pending + ongoing + resolved;
    if (total == 0) return;

    final segments = <(int, Color)>[
      (pending, IncidentPalette.pending),
      (ongoing, IncidentPalette.ongoing),
      (resolved, IncidentPalette.resolved),
    ];

    var startAngle = -math.pi / 2;
    for (final (value, color) in segments) {
      if (value <= 0) continue;
      final sweep = (value / total) * math.pi * 2;
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.pending != pending ||
        oldDelegate.ongoing != ongoing ||
        oldDelegate.resolved != resolved ||
        oldDelegate.trackColor != trackColor;
  }
}

/// Vertical column chart comparing Low, Medium, High, and Critical counts.
class SeverityColumnChart extends StatelessWidget {
  const SeverityColumnChart({
    super.key,
    required this.incidents,
  });

  final List<Incident> incidents;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final counts = <IncidentSeverity, int>{
      for (final s in IncidentSeverity.values)
        s: incidents.where((i) => i.severity == s).length,
    };
    final maxCount = counts.values.fold<int>(1, (a, b) => math.max(a, b));

    return SizedBox(
      height: 170,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: IncidentSeverity.values.map((severity) {
          final value = counts[severity] ?? 0;
          final barColor = IncidentPalette.forSeverity(severity);
          final heightFactor = value == 0 ? 0.04 : (value / maxCount).clamp(0.08, 1.0);

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '$value',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        heightFactor: heightFactor,
                        widthFactor: 0.72,
                        child: Container(
                          decoration: BoxDecoration(
                            color: value == 0
                                ? colors.outlineVariant.withValues(alpha: 0.45)
                                : barColor,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    severity.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Horizontal bar breakdown of incidents per category.
class CategoryBarChart extends StatelessWidget {
  const CategoryBarChart({
    super.key,
    required this.incidents,
  });

  final List<Incident> incidents;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final map = <IncidentCategory, int>{};
    for (final item in incidents) {
      final cat = IncidentCategory.fromLabel(item.category);
      map[cat] = (map[cat] ?? 0) + 1;
    }

    if (map.isEmpty) {
      return Text(
        'No category data yet.',
        style: TextStyle(color: colors.onSurfaceVariant),
      );
    }

    final sorted = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxValue = sorted.first.value;

    return Column(
      children: sorted.map((entry) {
        final category = entry.key;
        final count = entry.value;
        final ratio = maxValue == 0 ? 0.0 : count / maxValue;
        final pct = incidents.isEmpty ? 0 : ((count / incidents.length) * 100).round();

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(category.icon, size: 16, color: category.color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      category.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  Text(
                    '$count ($pct%)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 8,
                  backgroundColor: colors.outlineVariant.withValues(alpha: 0.45),
                  valueColor: AlwaysStoppedAnimation<Color>(category.color),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

/// Seven-day area/line trend chart displaying daily reported incident volume.
class TrendLineChart extends StatelessWidget {
  const TrendLineChart({
    super.key,
    required this.incidents,
  });

  final List<Incident> incidents;

  static const List<String> _weekdays = <String>[
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final days = List<DateTime>.generate(
      7,
      (i) => today.subtract(Duration(days: 6 - i)),
    );
    final values = days.map((day) {
      return incidents.where((item) {
        final ts = item.occurredAt ?? item.createdAt;
        return ts.year == day.year && ts.month == day.month && ts.day == day.day;
      }).length;
    }).toList();

    return Column(
      children: [
        SizedBox(
          height: 140,
          width: double.infinity,
          child: CustomPaint(
            painter: _TrendPainter(
              values: values,
              lineColor: colors.primary,
              gridColor: colors.outlineVariant.withValues(alpha: 0.55),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(days.length, (i) {
            return Expanded(
              child: Text(
                '${_weekdays[days[i].weekday - 1]}\n${values[i]}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  height: 1.25,
                  fontWeight: i == days.length - 1
                      ? FontWeight.w800
                      : FontWeight.w600,
                  color: i == days.length - 1
                      ? colors.primary
                      : colors.onSurfaceVariant,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.values,
    required this.lineColor,
    required this.gridColor,
  });

  final List<int> values;
  final Color lineColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final maxVal = values.fold<int>(1, (a, b) => math.max(a, b));
    const topPad = 14.0;
    const bottomPad = 8.0;
    final chartHeight = size.height - topPad - bottomPad;

    // Horizontal reference grid lines
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final y = topPad + (chartHeight / 2) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (values.isEmpty) return;

    final stepX = values.length == 1 ? size.width : size.width / (values.length - 1);
    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = stepX * i;
      final normalized = values[i] / maxVal;
      final y = topPad + chartHeight * (1 - normalized);
      points.add(Offset(x, y));
    }

    // Fill area under line
    final areaPath = Path()..moveTo(points.first.dx, size.height - bottomPad);
    for (final pt in points) {
      areaPath.lineTo(pt.dx, pt.dy);
    }
    areaPath.lineTo(points.last.dx, size.height - bottomPad);
    areaPath.close();

    final areaPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.28),
          lineColor.withValues(alpha: 0.02),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(areaPath, areaPaint);

    // Line stroke
    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      linePath.lineTo(points[i].dx, points[i].dy);
    }
    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, linePaint);

    // Data point dots
    for (final pt in points) {
      canvas.drawCircle(pt, 4.5, Paint()..color = Colors.white);
      canvas.drawCircle(
        pt,
        4.5,
        Paint()
          ..color = AppTheme.primaryBlue
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) {
    return oldDelegate.values != values || oldDelegate.lineColor != lineColor;
  }
}
