import 'package:material_ui/material_ui.dart';

import '../models/incident.dart';

/// Form screen for logging a new SafeNote incident report.
class AddIncidentScreen extends StatefulWidget {
  const AddIncidentScreen({
    super.key,
    required this.nextIncidentNumber,
    required this.onSubmitIncident,
  });

  final int nextIncidentNumber;
  final ValueChanged<Incident> onSubmitIncident;

  @override
  State<AddIncidentScreen> createState() => _AddIncidentScreenState();
}

class _AddIncidentScreenState extends State<AddIncidentScreen> {
  static const List<String> _categories = <String>[
    'Security',
    'Safety',
    'Access',
    'Compliance',
    'IT Ops',
    'General',
  ];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  String _category = _categories.first;
  IncidentSeverity _severity = IncidentSeverity.medium;
  IncidentStatus _status = IncidentStatus.pending;

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final incident = Incident(
      id: 'INC-${widget.nextIncidentNumber}',
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _category,
      location: _locationController.text.trim(),
      status: _status,
      severity: _severity,
      createdAt: DateTime.now(),
    );

    widget.onSubmitIncident(incident);

    _titleController.clear();
    _locationController.clear();
    _descriptionController.clear();
    setState(() {
      _category = _categories.first;
      _severity = IncidentSeverity.medium;
      _status = IncidentStatus.pending;
    });
    _formKey.currentState?.reset();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Add Incident')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'New incident report',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Record details clearly so your team can track and resolve it.',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),

                  TextFormField(
                    controller: _titleController,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.sentences,
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return 'Please enter an incident title';
                      if (text.length < 4) return 'Title must be at least 4 characters';
                      return null;
                    },
                    decoration: const InputDecoration(
                      labelText: 'Incident title',
                      hintText: 'e.g. Unauthorized door access',
                      prefixIcon: Icon(Icons.title_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),

                  TextFormField(
                    controller: _locationController,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    validator: (value) {
                      if ((value?.trim() ?? '').isEmpty) {
                        return 'Please enter the location';
                      }
                      return null;
                    },
                    decoration: const InputDecoration(
                      labelText: 'Location',
                      hintText: 'e.g. Main Lobby · Floor 1',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),

                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    items: _categories
                        .map(
                          (cat) => DropdownMenuItem<String>(
                            value: cat,
                            child: Text(cat),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => _category = value);
                    },
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Text(
                    'Severity',
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<IncidentSeverity>(
                    segments: IncidentSeverity.values
                        .map(
                          (sev) => ButtonSegment<IncidentSeverity>(
                            value: sev,
                            label: Text(sev.label),
                          ),
                        )
                        .toList(),
                    selected: {_severity},
                    onSelectionChanged: (selection) => setState(
                      () => _severity = selection.first,
                    ),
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
                    segments: IncidentStatus.values
                        .map(
                          (st) => ButtonSegment<IncidentStatus>(
                            value: st,
                            label: Text(st.label),
                          ),
                        )
                        .toList(),
                    selected: {_status},
                    onSelectionChanged: (selection) => setState(
                      () => _status = selection.first,
                    ),
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 4,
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
                      labelText: 'Description',
                      hintText: 'Summarize what happened and any immediate action taken...',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 22),

                  FilledButton.icon(
                    onPressed: _submit,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                    ),
                    icon: const Icon(Icons.add_task_rounded),
                    label: const Text('Submit Report'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
