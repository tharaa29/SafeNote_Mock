import 'package:material_ui/material_ui.dart';

import '../models/incident.dart';
import '../services/photo_service.dart';
import '../theme/app_theme.dart';

/// Interactive photo capture & upload widget for SafeNote incident reports.
class PhotoAttachmentSection extends StatefulWidget {
  const PhotoAttachmentSection({
    super.key,
    required this.photos,
    required this.onPhotosChanged,
  });

  final List<IncidentPhoto> photos;
  final ValueChanged<List<IncidentPhoto>> onPhotosChanged;

  @override
  State<PhotoAttachmentSection> createState() => _PhotoAttachmentSectionState();
}

class _PhotoAttachmentSectionState extends State<PhotoAttachmentSection> {
  bool _isLoading = false;
  String? _statusMessage;

  bool get _canAddMore => widget.photos.length < PhotoService.maxPhotosPerIncident;

  Future<void> _capturePhoto() async {
    if (!_canAddMore || _isLoading) return;
    setState(() {
      _isLoading = true;
      _statusMessage = null;
    });

    final result = await PhotoService.captureFromCamera();
    if (!mounted) return;

    setState(() {
      _isLoading = false;
      _statusMessage = result.errorMessage;
    });

    if (result.photos.isNotEmpty) {
      widget.onPhotosChanged(<IncidentPhoto>[...widget.photos, ...result.photos]);
    }
  }

  Future<void> _uploadPhotos() async {
    if (!_canAddMore || _isLoading) return;
    setState(() {
      _isLoading = true;
      _statusMessage = null;
    });

    final remaining = PhotoService.maxPhotosPerIncident - widget.photos.length;
    final result = await PhotoService.pickFromGallery(remainingSlots: remaining);
    if (!mounted) return;

    setState(() {
      _isLoading = false;
      _statusMessage = result.errorMessage;
    });

    if (result.photos.isNotEmpty) {
      widget.onPhotosChanged(<IncidentPhoto>[...widget.photos, ...result.photos]);
    }
  }

  void _removePhoto(int index) {
    final updated = List<IncidentPhoto>.from(widget.photos)..removeAt(index);
    widget.onPhotosChanged(updated);
    if (_statusMessage != null) {
      setState(() => _statusMessage = null);
    }
  }

  void _previewPhoto(IncidentPhoto photo) {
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
                photo.name,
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
              constraints: const BoxConstraints(maxHeight: 420),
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'Incident photos (optional)',
              style: textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${widget.photos.length}/${PhotoService.maxPhotosPerIncident}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: colors.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _canAddMore && !_isLoading ? _capturePhoto : null,
                icon: const Icon(Icons.camera_alt_outlined, size: 18),
                label: const Text('Take Photo'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _canAddMore && !_isLoading ? _uploadPhotos : null,
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Upload Photo'),
              ),
            ),
          ],
        ),
        if (_isLoading) ...[
          const SizedBox(height: 10),
          const LinearProgressIndicator(),
        ],
        if (_statusMessage != null) ...[
          const SizedBox(height: 8),
          Text(
            _statusMessage!,
            style: textTheme.bodySmall?.copyWith(
              color: colors.error,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (widget.photos.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkBackground : AppTheme.softBlueTint,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_photo_alternate_outlined,
                  color: colors.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Attach visual evidence using camera or gallery',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.photos.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final photo = widget.photos[index];
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    GestureDetector(
                      onTap: () => _previewPhoto(photo),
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
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: () => _removePhoto(index),
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }
}

/// Compact read-only horizontal thumbnail strip shown on saved incident cards.
class IncidentPhotoStrip extends StatelessWidget {
  const IncidentPhotoStrip({
    super.key,
    required this.photos,
  });

  final List<IncidentPhoto> photos;

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SizedBox(
        height: 54,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: photos.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final photo = photos[index];
            return Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colors.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.memory(
                photo.decodeBytes(),
                fit: BoxFit.cover,
                cacheWidth: 162,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => Icon(
                  Icons.broken_image_outlined,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
