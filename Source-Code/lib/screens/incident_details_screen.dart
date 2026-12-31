import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/incident.dart';
import '../services/pdf_report_service.dart';
import '../theme/app_theme.dart';
import '../utils/date_time_utils.dart';
import '../widgets/category_badge.dart';
import '../widgets/incident_status_widgets.dart';
import '../widgets/pdf_export_sheet.dart';
import '../widgets/status_tracker_stepper.dart';
import 'add_incident_screen.dart';

/// Opens a confirmation dialog before deleting an [Incident].
Future<bool> confirmDeleteIncident(
  BuildContext context, {
  required Incident incident,
}) async {
  final colors = Theme.of(context).colorScheme;
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: Icon(Icons.delete_outline_rounded, color: colors.error, size: 32),
      title: Text('Delete ${incident.id}?'),
      content: Text(
        'Permanently remove "${incident.title}" from your encrypted local database?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: colors.error,
            foregroundColor: colors.onError,
          ),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return result == true;
}

/// Opens [AddIncidentScreen] prefilled to edit an existing [Incident].
Future<void> openEditIncident(
  BuildContext context, {
  required Incident incident,
  required ValueChanged<Incident> onUpdateIncident,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (editContext) => AddIncidentScreen(
        nextIncidentNumber: 0,
        existingIncident: incident,
        onSubmitIncident: (updated) {
          onUpdateIncident(updated);
          Navigator.of(editContext).pop();
        },
      ),
    ),
  );
}

/// Opens the full-page [IncidentDetailsScreen] for an [Incident].
Future<void> openIncidentDetails(
  BuildContext context, {
  required Incident incident,
  ValueChanged<Incident>? onUpdateIncident,
  ValueChanged<String>? onDeleteIncident,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => IncidentDetailsScreen(
        incident: incident,
        onUpdateIncident: onUpdateIncident,
        onDeleteIncident: onDeleteIncident,
      ),
    ),
  );
}

/// Full-page screen showing complete metadata, timeline, reporter details,
/// GPS coordinates, evidence notes, and zoomable photos for an [Incident].
class IncidentDetailsScreen extends StatefulWidget {
  const IncidentDetailsScreen({
    super.key,
    required this.incident,
    this.onUpdateIncident,
    this.onDeleteIncident,
  });

  final Incident incident;
  final ValueChanged<Incident>? onUpdateIncident;
  final ValueChanged<String>? onDeleteIncident;

  @override
  State<IncidentDetailsScreen> createState() => _IncidentDetailsScreenState();
}

class _IncidentDetailsScreenState extends State<IncidentDetailsScreen> {
  late Incident _incident;

  @override
  void initState() {
    super.initState();
    _incident = widget.incident;
  }

  void _updateStatus(IncidentStatus status) {
    if (_incident.status == status) return;
    final now = DateTime.now();
    final history = <StatusChange>[
      ..._incident.statusHistory,
      StatusChange(
        status: status,
        changedAt: now,
        note: 'Changed from ${_incident.status.label} to ${status.label}',
      ),
    ];
    final updated = _incident.copyWith(
      status: status,
      updatedAt: now,
      statusHistory: history,
    );
    setState(() => _incident = updated);
    widget.onUpdateIncident?.call(updated);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${updated.id} marked as ${status.label}'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _editIncident() async {
    if (widget.onUpdateIncident == null) return;
    await openEditIncident(
      context,
      incident: _incident,
      onUpdateIncident: (updated) {
        widget.onUpdateIncident!(updated);
        if (mounted) {
          setState(() => _incident = updated);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${updated.id} updated'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
    );
  }

  Future<void> _deleteIncident() async {
    if (widget.onDeleteIncident == null) return;
    final confirmed = await confirmDeleteIncident(context, incident: _incident);
    if (!confirmed || !mounted) return;
    final id = _incident.id;
    Navigator.of(context).pop();
    widget.onDeleteIncident!(id);
  }

  Future<void> _exportPdf() async {
    final doc = PdfReportService.generateIncidentPdf(_incident);
    await showPdfExportSheet(context, document: doc);
  }

  Future<void> _copySummary() async {
    final timestamp = _incident.occurredAt ?? _incident.createdAt;
    final summary = StringBuffer()
      ..writeln('SafeNote Incident Report — ${_incident.id}')
      ..writeln('Title: ${_incident.title}')
      ..writeln('Category: ${_incident.category}')
      ..writeln('Status: ${_incident.status.label}')
      ..writeln('Priority: ${_incident.severity.label}')
      ..writeln('Location: ${_incident.location}')
      ..writelnIf(_incident.hasCoordinates, 'GPS: ${_incident.formattedCoordinates}')
      ..writeln('Recorded: ${DateTimeUtils.formatDateTime(timestamp)}')
      ..writeln('Reported by: ${_incident.displayReporter}')
      ..writelnIf(
        !_incident.isAnonymous && _incident.contactPhone.isNotEmpty,
        'Contact: ${_incident.contactPhone}',
      )
      ..writelnIf(_incident.evidenceNote.isNotEmpty, 'Evidence: ${_incident.evidenceNote}')
      ..writeln('Description: ${_incident.description}');

    await Clipboard.setData(ClipboardData(text: summary.toString().trim()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Incident summary copied to clipboard'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _copyCoordinates() async {
    await Clipboard.setData(ClipboardData(text: _incident.formattedCoordinates));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('GPS coordinates copied'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openPhotoViewer(int initialIndex) {
    final photo = _incident.photos[initialIndex];
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: Text(
                '${photo.name} (${initialIndex + 1}/${_incident.photos.length})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15),
              ),
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 460),
              child: InteractiveViewer(
                child: Image.memory(
                  photo.decodeBytes(),
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Padding(
                    padding: EdgeInsets.all(32),
                    child: Icon(Icons.broken_image_rounded, size: 48),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final severityColor = IncidentPalette.forSeverity(_incident.severity);
    final occurredAt = _incident.occurredAt ?? _incident.createdAt;

    return Scaffold(
      appBar: AppBar(
        title: Text(_incident.id),
        actions: [
          if (widget.onUpdateIncident != null)
            IconButton(
              onPressed: _editIncident,
              tooltip: 'Edit incident',
              icon: const Icon(Icons.edit_outlined),
            ),
          if (widget.onDeleteIncident != null)
            IconButton(
              onPressed: _deleteIncident,
              tooltip: 'Delete incident',
              icon: Icon(Icons.delete_outline_rounded, color: colors.error),
            ),
          IconButton(
            onPressed: _exportPdf,
            tooltip: 'Export PDF',
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
          IconButton(
            onPressed: _copySummary,
            tooltip: 'Copy incident summary',
            icon: const Icon(Icons.copy_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          // Hero summary card
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 5,
                  width: double.infinity,
                  color: severityColor,
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          CategoryBadge(categoryLabel: _incident.category),
                          IncidentStatusBadge(status: _incident.status),
                          IncidentSeverityBadge(severity: _incident.severity),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _incident.title,
                        style: textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _incident.description,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                          height: 1.55,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),
          _DetailSectionCard(
            icon: Icons.track_changes_rounded,
            title: widget.onUpdateIncident != null
                ? 'Status tracker (tap to update)'
                : 'Status tracker',
            child: StatusTrackerStepper(
              currentStatus: _incident.status,
              onStatusSelected:
                  widget.onUpdateIncident != null ? _updateStatus : null,
            ),
          ),

          const SizedBox(height: 14),

          // Location & GPS card
          _DetailSectionCard(
            icon: _incident.hasCoordinates
                ? Icons.gps_fixed_rounded
                : Icons.location_on_outlined,
            title: 'Location',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _incident.location,
                  style: textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                if (_incident.hasCoordinates)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkBackground : AppTheme.softBlueTint,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.pin_drop_rounded, size: 17, color: colors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'GPS: ${_incident.formattedCoordinates}',
                            style: textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colors.primary,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _copyCoordinates,
                          tooltip: 'Copy coordinates',
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            Icons.copy_rounded,
                            size: 16,
                            color: colors.primary,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Text(
                    'Entered manually (no GPS coordinates attached)',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Timeline card
          _DetailSectionCard(
            icon: Icons.schedule_rounded,
            title: 'Timeline',
            child: Column(
              children: [
                _TimelineRow(
                  color: colors.primary,
                  title: 'Incident occurred',
                  subtitle:
                      '${DateTimeUtils.formatDateTime(occurredAt)} (${DateTimeUtils.formatRelative(occurredAt)})',
                  showLine: true,
                ),
                _TimelineRow(
                  color: const Color(0xFF16A34A),
                  title: 'Saved to encrypted database',
                  subtitle: DateTimeUtils.formatDateTime(_incident.createdAt),
                  showLine: _incident.statusHistory.isNotEmpty || _incident.updatedAt != null,
                ),
                ...List.generate(_incident.statusHistory.length, (i) {
                  final entry = _incident.statusHistory[i];
                  final isLastHistory = i == _incident.statusHistory.length - 1;
                  return _TimelineRow(
                    color: IncidentPalette.forStatus(entry.status),
                    title: 'Status: ${entry.status.label}',
                    subtitle: entry.note.isNotEmpty
                        ? '${entry.note} · ${DateTimeUtils.formatDateTime(entry.changedAt)}'
                        : DateTimeUtils.formatDateTime(entry.changedAt),
                    showLine: !isLastHistory || _incident.updatedAt != null,
                  );
                }),
                if (_incident.updatedAt != null)
                  _TimelineRow(
                    color: const Color(0xFF0284C7),
                    title: 'Last updated',
                    subtitle: DateTimeUtils.formatDateTime(_incident.updatedAt!),
                    showLine: false,
                  ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Reporter & confidentiality card
          _DetailSectionCard(
            icon: _incident.isAnonymous
                ? Icons.visibility_off_outlined
                : Icons.person_outline_rounded,
            title: 'Reporter & confidentiality',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _incident.displayReporter,
                      style: textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                      ),
                    ),
                    if (_incident.isAnonymous) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'CONFIDENTIAL',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: colors.onPrimaryContainer,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _incident.isAnonymous
                      ? 'Identity hidden by reporter preference.'
                      : (_incident.contactPhone.isNotEmpty
                          ? 'Contact: ${_incident.contactPhone}'
                          : 'No contact phone provided.'),
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Evidence / reference note card
          _DetailSectionCard(
            icon: Icons.attach_file_rounded,
            title: 'Evidence & reference note',
            child: Text(
              _incident.evidenceNote.isNotEmpty
                  ? _incident.evidenceNote
                  : 'No additional evidence or reference note attached.',
              style: textTheme.bodyMedium?.copyWith(
                color: _incident.evidenceNote.isNotEmpty
                    ? colors.onSurface
                    : colors.onSurfaceVariant,
                fontStyle: _incident.evidenceNote.isEmpty
                    ? FontStyle.italic
                    : FontStyle.normal,
                height: 1.45,
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Photos card
          _DetailSectionCard(
            icon: Icons.photo_library_outlined,
            title: 'Attached photos (${_incident.photos.length})',
            child: _incident.photos.isEmpty
                ? Text(
                    'No photos attached to this report.',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  )
                : Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: List.generate(_incident.photos.length, (index) {
                      final photo = _incident.photos[index];
                      return GestureDetector(
                        onTap: () => _openPhotoViewer(index),
                        child: Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: colors.outlineVariant),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.memory(
                            photo.decodeBytes(),
                            fit: BoxFit.cover,
                            cacheWidth: 288,
                            gaplessPlayback: true,
                            errorBuilder: (_, _, _) => Icon(
                              Icons.broken_image_outlined,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
          ),

          const SizedBox(height: 18),

          OutlinedButton.icon(
            onPressed: _copySummary,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copy Full Report Summary'),
          ),
          if (widget.onUpdateIncident != null || widget.onDeleteIncident != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (widget.onUpdateIncident != null)
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _editIncident,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      icon: const Icon(Icons.edit_rounded, size: 18),
                      label: const Text('Edit Report'),
                    ),
                  ),
                if (widget.onUpdateIncident != null &&
                    widget.onDeleteIncident != null)
                  const SizedBox(width: 12),
                if (widget.onDeleteIncident != null)
                  OutlinedButton.icon(
                    onPressed: _deleteIncident,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.error,
                      side: BorderSide(color: colors.error.withValues(alpha: 0.6)),
                      minimumSize: const Size(120, 48),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('Delete'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailSectionCard extends StatelessWidget {
  const _DetailSectionCard({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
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
                Icon(icon, size: 18, color: colors.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colors.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.color,
    required this.title,
    required this.subtitle,
    required this.showLine,
  });

  final Color color;
  final String title;
  final String subtitle;
  final bool showLine;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            if (showLine)
              Container(
                width: 2,
                height: 30,
                color: colors.outlineVariant,
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: showLine ? 12 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

extension on StringBuffer {
  void writelnIf(bool condition, String line) {
    if (condition) writeln(line);
  }
}
