import 'package:material_ui/material_ui.dart';

import '../models/incident.dart';
import '../models/incident_category.dart';
import '../models/user_profile.dart';
import '../services/location_service.dart';
import '../theme/app_theme.dart';
import '../utils/date_time_utils.dart';
import '../widgets/incident_status_widgets.dart';
import '../widgets/photo_attachment_section.dart';

/// Comprehensive blue-white form for reporting new or editing existing SafeNote incidents.
class AddIncidentScreen extends StatefulWidget {
  const AddIncidentScreen({
    super.key,
    required this.nextIncidentNumber,
    required this.onSubmitIncident,
    this.userProfile,
    this.existingIncident,
  });

  final int nextIncidentNumber;
  final ValueChanged<Incident> onSubmitIncident;
  final UserProfile? userProfile;
  final Incident? existingIncident;

  bool get isEditing => existingIncident != null;

  @override
  State<AddIncidentScreen> createState() => _AddIncidentScreenState();
}

class _AddIncidentScreenState extends State<AddIncidentScreen> {
  static final RegExp _phonePattern = RegExp(r'^[+\d][\d\s\-()]{6,19}$');

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _customCategoryController = TextEditingController();
  final TextEditingController _reporterController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _evidenceController = TextEditingController();

  IncidentCategory _category = IncidentCategory.security;
  IncidentSeverity _severity = IncidentSeverity.medium;
  IncidentStatus _status = IncidentStatus.pending;
  DateTime _occurredAt = DateTime.now();
  bool _autoTimestamp = true;
  bool _isAnonymous = false;
  bool _showValidationBanner = false;
  List<IncidentPhoto> _photos = const <IncidentPhoto>[];
  double? _latitude;
  double? _longitude;
  double? _gpsAccuracy;
  bool _isFetchingLocation = false;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingIncident;
    if (existing != null) {
      _titleController.text = existing.title;
      _locationController.text = existing.location;
      _descriptionController.text = existing.description;
      _evidenceController.text = existing.evidenceNote;
      _reporterController.text = existing.reportedBy;
      _phoneController.text = existing.contactPhone;

      final resolvedCategory = IncidentCategory.fromLabel(existing.category);
      _category = resolvedCategory;
      if (resolvedCategory == IncidentCategory.other &&
          existing.category.trim().toLowerCase() != 'other' &&
          existing.category.trim().toLowerCase() != 'general') {
        _customCategoryController.text = existing.category.trim();
      }
      _severity = existing.severity;
      _status = existing.status;
      _occurredAt = existing.occurredAt ?? existing.createdAt;
      _autoTimestamp = false;
      _isAnonymous = existing.isAnonymous;
      _photos = List<IncidentPhoto>.from(existing.photos);
      _latitude = existing.latitude;
      _longitude = existing.longitude;
    } else {
      _prefillReporter();
    }
  }

  @override
  void didUpdateWidget(covariant AddIncidentScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isEditing && oldWidget.userProfile != widget.userProfile) {
      if (_reporterController.text.isEmpty) {
        _reporterController.text = widget.userProfile?.displayName ?? '';
      }
      if (_phoneController.text.isEmpty) {
        _phoneController.text = widget.userProfile?.phone ?? '';
      }
    }
  }

  void _prefillReporter() {
    _reporterController.text = widget.userProfile?.displayName ?? '';
    _phoneController.text = widget.userProfile?.phone ?? '';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _customCategoryController.dispose();
    _reporterController.dispose();
    _phoneController.dispose();
    _evidenceController.dispose();
    super.dispose();
  }

  String _severityHint(IncidentSeverity severity) => switch (severity) {
        IncidentSeverity.low => 'Minor issue — routine follow-up.',
        IncidentSeverity.medium => 'Moderate impact — review soon.',
        IncidentSeverity.high => 'Urgent priority — needs immediate attention.',
        IncidentSeverity.critical => 'Critical emergency — escalate immediately.',
      };

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _occurredAt.isAfter(now) ? now : _occurredAt,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _occurredAt = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _occurredAt.hour,
        _occurredAt.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_occurredAt),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _occurredAt = DateTime(
        _occurredAt.year,
        _occurredAt.month,
        _occurredAt.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  bool get _hasDraftInput {
    return _titleController.text.trim().isNotEmpty ||
        _locationController.text.trim().isNotEmpty ||
        _descriptionController.text.trim().isNotEmpty ||
        _evidenceController.text.trim().isNotEmpty ||
        _photos.isNotEmpty;
  }

  Future<void> _confirmClear() async {
    if (!_hasDraftInput) {
      _resetForm();
      return;
    }
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear report draft?'),
        content: const Text(
          'All details entered in this incident form will be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (shouldClear == true && mounted) {
      _resetForm();
    }
  }

  Future<void> _useCurrentLocation() async {
    if (_isFetchingLocation) return;
    setState(() {
      _isFetchingLocation = true;
      _locationError = null;
    });

    final result = await LocationService.getCurrentLocation();
    if (!mounted) return;

    if (!result.success) {
      setState(() {
        _isFetchingLocation = false;
        _locationError = result.errorMessage;
      });
      return;
    }

    setState(() {
      _isFetchingLocation = false;
      _latitude = result.latitude;
      _longitude = result.longitude;
      _gpsAccuracy = result.accuracyMeters;
      if (_locationController.text.trim().isEmpty) {
        _locationController.text = 'GPS (${result.formattedCoordinates})';
      }
    });
  }

  void _clearGpsPin() {
    setState(() {
      _latitude = null;
      _longitude = null;
      _gpsAccuracy = null;
      _locationError = null;
    });
  }

  void _resetForm() {
    _titleController.clear();
    _locationController.clear();
    _descriptionController.clear();
    _customCategoryController.clear();
    _evidenceController.clear();
    _prefillReporter();
    setState(() {
      _category = IncidentCategory.security;
      _severity = IncidentSeverity.medium;
      _status = IncidentStatus.pending;
      _occurredAt = DateTime.now();
      _autoTimestamp = true;
      _isAnonymous = false;
      _showValidationBanner = false;
      _photos = const <IncidentPhoto>[];
      _latitude = null;
      _longitude = null;
      _gpsAccuracy = null;
      _locationError = null;
      _isFetchingLocation = false;
    });
    _formKey.currentState?.reset();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      setState(() => _showValidationBanner = true);
      return;
    }

    final customLabel = _customCategoryController.text.trim();
    final categoryLabel =
        _category == IncidentCategory.other && customLabel.isNotEmpty
            ? customLabel
            : _category.label;

    final recordedNow = DateTime.now();
    final existing = widget.existingIncident;
    final history = existing == null
        ? <StatusChange>[
            StatusChange(
              status: _status,
              changedAt: recordedNow,
              note: 'Initial status on submission',
            ),
          ]
        : (existing.status != _status
            ? <StatusChange>[
                ...existing.statusHistory,
                StatusChange(
                  status: _status,
                  changedAt: recordedNow,
                  note: 'Changed from ${existing.status.label} to ${_status.label}',
                ),
              ]
            : existing.statusHistory);
    final incident = Incident(
      id: existing?.id ?? 'INC-${widget.nextIncidentNumber}',
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      category: categoryLabel,
      location: _locationController.text.trim(),
      status: _status,
      severity: _severity,
      createdAt: existing?.createdAt ?? recordedNow,
      updatedAt: existing != null ? recordedNow : null,
      occurredAt: _autoTimestamp ? recordedNow : _occurredAt,
      reportedBy: _isAnonymous ? '' : _reporterController.text.trim(),
      contactPhone: _isAnonymous ? '' : _phoneController.text.trim(),
      isAnonymous: _isAnonymous,
      evidenceNote: _evidenceController.text.trim(),
      photos: _photos,
      latitude: _latitude,
      longitude: _longitude,
      statusHistory: history,
    );

    widget.onSubmitIncident(incident);
    if (!widget.isEditing) {
      _resetForm();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final severityColor = IncidentPalette.forSeverity(_severity);

    final reportIdLabel = widget.existingIncident?.id ?? 'INC-${widget.nextIncidentNumber}';

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Incident' : 'Report Incident'),
        actions: [
          if (!widget.isEditing)
            TextButton.icon(
              onPressed: _confirmClear,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Clear'),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Report ID header banner
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: AppTheme.brandGradient,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryBlue.withValues(alpha: 0.22),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.report_gmailerrorred_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.isEditing
                                ? 'Update Incident Report'
                                : 'New Incident Report',
                            style: textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.isEditing
                                ? 'Changes are re-encrypted and saved locally'
                                : 'Saved locally & synced to your Dashboard',
                            style: textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.88),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        reportIdLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (_showValidationBanner) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.errorContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        color: colors.onErrorContainer,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Please complete the highlighted required fields before submitting.',
                          style: TextStyle(
                            color: colors.onErrorContainer,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Section 1: Incident Details
              _SectionCard(
                icon: Icons.description_outlined,
                title: 'Incident details',
                children: [
                  TextFormField(
                    controller: _titleController,
                    maxLength: 80,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.sentences,
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return 'Please enter an incident title';
                      if (text.length < 4) return 'Title must be at least 4 characters';
                      return null;
                    },
                    decoration: const InputDecoration(
                      labelText: 'Incident title *',
                      hintText: 'e.g. Unauthorized door access',
                      prefixIcon: Icon(Icons.title_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Category',
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: IncidentCategory.values.map((category) {
                      final isSelected = _category == category;
                      return ChoiceChip(
                        avatar: Icon(
                          category.icon,
                          size: 16,
                          color: isSelected ? category.color : colors.onSurfaceVariant,
                        ),
                        label: Text(category.label),
                        selected: isSelected,
                        showCheckmark: false,
                        selectedColor: category.color.withValues(alpha: 0.16),
                        side: BorderSide(
                          color: isSelected ? category.color : colors.outlineVariant,
                          width: isSelected ? 1.4 : 1,
                        ),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected ? category.color : colors.onSurface,
                        ),
                        onSelected: (_) => setState(() => _category = category),
                      );
                    }).toList(),
                  ),
                  if (_category == IncidentCategory.other) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _customCategoryController,
                      maxLength: 30,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Custom category (optional)',
                        hintText: 'e.g. Environment, Logistics',
                        prefixIcon: Icon(Icons.edit_outlined),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 4,
                    maxLength: 500,
                    textCapitalization: TextCapitalization.sentences,
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return 'Please describe the incident';
                      if (text.length < 10) {
                        return 'Add at least 10 characters of detail';
                      }
                      return null;
                    },
                    decoration: const InputDecoration(
                      labelText: 'Description *',
                      hintText: 'Summarize what happened, who was involved, and immediate actions...',
                      alignLabelWithHint: true,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Section 2: Location & Time
              _SectionCard(
                icon: Icons.location_on_outlined,
                title: 'Location & time',
                children: [
                  TextFormField(
                    controller: _locationController,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    validator: (value) {
                      if ((value?.trim() ?? '').isEmpty) {
                        return 'Please enter the incident location';
                      }
                      return null;
                    },
                    decoration: const InputDecoration(
                      labelText: 'Location (manual or GPS) *',
                      hintText: 'e.g. Main Lobby · Floor 1',
                      prefixIcon: Icon(Icons.place_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isFetchingLocation ? null : _useCurrentLocation,
                          icon: _isFetchingLocation
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.my_location_rounded, size: 18),
                          label: Text(
                            _isFetchingLocation
                                ? 'Detecting GPS...'
                                : 'Use Current GPS',
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_latitude != null && _longitude != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.gps_fixed_rounded,
                            size: 16,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)}'
                              '${_gpsAccuracy != null ? '  (±${_gpsAccuracy!.round()}m)' : ''}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _clearGpsPin,
                            tooltip: 'Remove GPS pin',
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_locationError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _locationError!,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.error,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 18,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Date & time',
                                    style: textTheme.labelMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: colors.onSurface,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  if (_autoTimestamp)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.primary,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: const Text(
                                        'AUTO',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              Text(
                                _autoTimestamp
                                    ? 'Recorded automatically (${DateTimeUtils.formatDateTime(_occurredAt)})'
                                    : DateTimeUtils.formatDateTime(_occurredAt),
                                style: textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => setState(() {
                            _autoTimestamp = !_autoTimestamp;
                            if (_autoTimestamp) {
                              _occurredAt = DateTime.now();
                            }
                          }),
                          child: Text(_autoTimestamp ? 'Adjust' : 'Auto'),
                        ),
                      ],
                    ),
                  ),
                  if (!_autoTimestamp) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _PickerTile(
                            icon: Icons.calendar_today_rounded,
                            label: 'Date',
                            value: DateTimeUtils.formatDate(_occurredAt),
                            onTap: _pickDate,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _PickerTile(
                            icon: Icons.schedule_rounded,
                            label: 'Time',
                            value: DateTimeUtils.formatTime(_occurredAt),
                            onTap: _pickTime,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),

              const SizedBox(height: 14),

              // Section 3: Priority & Status
              _SectionCard(
                icon: Icons.flag_outlined,
                title: 'Priority & status',
                children: [
                  Text(
                    'Severity level',
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: IncidentSeverity.values.map((sev) {
                      final isSelected = _severity == sev;
                      final color = IncidentPalette.forSeverity(sev);
                      return ChoiceChip(
                        avatar: Icon(
                          IncidentPalette.iconForSeverity(sev),
                          size: 16,
                          color: isSelected ? color : colors.onSurfaceVariant,
                        ),
                        label: Text(sev.label),
                        selected: isSelected,
                        showCheckmark: false,
                        selectedColor: color.withValues(alpha: 0.16),
                        side: BorderSide(
                          color: isSelected ? color : colors.outlineVariant,
                          width: isSelected ? 1.4 : 1,
                        ),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected ? color : colors.onSurface,
                        ),
                        onSelected: (_) => setState(() => _severity = sev),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: severityColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _severityHint(_severity),
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Initial status',
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<IncidentStatus>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    segments: IncidentStatus.values
                        .map(
                          (st) => ButtonSegment<IncidentStatus>(
                            value: st,
                            label: Text(
                              st.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    selected: {_status},
                    onSelectionChanged: (selection) => setState(
                      () => _status = selection.first,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Section 4: Reporter & Confidentiality
              _SectionCard(
                icon: Icons.verified_user_outlined,
                title: 'Reporter & confidentiality',
                children: [
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: _isAnonymous,
                    onChanged: (value) => setState(() => _isAnonymous = value),
                    title: Text(
                      'Report anonymously',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                      ),
                    ),
                    subtitle: Text(
                      'Hide your name and contact number on this report.',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (!_isAnonymous) ...[
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _reporterController,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Reported by',
                        hintText: 'Your full name',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (_isAnonymous) return null;
                        final phone = value?.trim() ?? '';
                        if (phone.isEmpty) return null;
                        if (!_phonePattern.hasMatch(phone)) {
                          return 'Enter a valid contact number';
                        }
                        return null;
                      },
                      decoration: const InputDecoration(
                        labelText: 'Contact phone (optional)',
                        hintText: '+91 98765 43210',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _evidenceController,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'Evidence / reference note (optional)',
                      hintText: 'e.g. CCTV cam #3, ticket ref, or photo ID',
                      prefixIcon: Icon(Icons.attach_file_rounded),
                    ),
                  ),
                  const SizedBox(height: 16),
                  PhotoAttachmentSection(
                    photos: _photos,
                    onPhotosChanged: (updated) => setState(() => _photos = updated),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Action buttons
              Row(
                children: [
                  OutlinedButton(
                    onPressed: widget.isEditing
                        ? () => Navigator.of(context).pop()
                        : _confirmClear,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(100, 52),
                    ),
                    child: Text(widget.isEditing ? 'Cancel' : 'Clear'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _submit,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      icon: Icon(
                        widget.isEditing
                            ? Icons.save_rounded
                            : Icons.send_rounded,
                        size: 19,
                      ),
                      label: Text(
                        widget.isEditing ? 'Save Changes' : 'Submit Report',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.icon,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: isDark ? AppTheme.darkBackground : AppTheme.softBlueTint,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 17, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: colors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
