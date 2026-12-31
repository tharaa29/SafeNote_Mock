import 'package:material_ui/material_ui.dart';

import '../models/incident.dart';
import '../services/incident_service.dart';
import '../theme/app_theme.dart';
import '../widgets/analytics_charts.dart';

/// Opens the [AnalyticsScreen] displaying incident charts and trends.
Future<void> openAnalyticsScreen(
  BuildContext context, {
  required List<Incident> incidents,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => AnalyticsScreen(incidents: incidents),
    ),
  );
}

/// Visual statistics dashboard with donut, trend, severity, and category charts.
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({
    super.key,
    required this.incidents,
  });

  final List<Incident> incidents;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final counts = IncidentCounts.fromList(incidents);

    final openCritical = incidents
        .where(
          (i) =>
              i.severity == IncidentSeverity.critical &&
              i.status != IncidentStatus.resolved,
        )
        .length;

    final now = DateTime.now();
    final weekStart = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 6));
    final last7Count = incidents.where((item) {
      final ts = item.occurredAt ?? item.createdAt;
      final day = DateTime(ts.year, ts.month, ts.day);
      return !day.isBefore(weekStart);
    }).length;
    final avgPerDay = (last7Count / 7).toStringAsFixed(1);

    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: incidents.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 32,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.bar_chart_rounded,
                          size: 44,
                          color: colors.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No analytics data yet',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Submit incident reports to visualize trends and breakdowns.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                // Summary KPI banner
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: AppTheme.brandGradient,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _BannerMetric(
                          label: 'Total',
                          value: '${counts.total}',
                        ),
                      ),
                      Expanded(
                        child: _BannerMetric(
                          label: 'Resolved',
                          value: '${(counts.resolutionRate * 100).round()}%',
                        ),
                      ),
                      Expanded(
                        child: _BannerMetric(
                          label: 'Critical',
                          value: '$openCritical',
                        ),
                      ),
                      Expanded(
                        child: _BannerMetric(
                          label: 'Avg/Day',
                          value: avgPerDay,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                _ChartCard(
                  icon: Icons.donut_large_rounded,
                  title: 'Status Breakdown',
                  subtitle: 'Pending, In Progress, and Resolved share',
                  child: StatusDonutChart(counts: counts),
                ),

                const SizedBox(height: 14),

                _ChartCard(
                  icon: Icons.show_chart_rounded,
                  title: '7-Day Incident Trend',
                  subtitle: 'Daily reported volume over the past week',
                  child: TrendLineChart(incidents: incidents),
                ),

                const SizedBox(height: 14),

                _ChartCard(
                  icon: Icons.bar_chart_rounded,
                  title: 'Incidents by Priority',
                  subtitle: 'Distribution across Low, Medium, High, and Critical',
                  child: SeverityColumnChart(incidents: incidents),
                ),

                const SizedBox(height: 14),

                _ChartCard(
                  icon: Icons.category_outlined,
                  title: 'Incidents by Category',
                  subtitle: 'Ranked share across incident types',
                  child: CategoryBarChart(incidents: incidents),
                ),
              ],
            ),
    );
  }
}

class _BannerMetric extends StatelessWidget {
  const _BannerMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.85),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 19, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}
