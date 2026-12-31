import 'dart:convert';

import 'package:image_picker/image_picker.dart';

import '../models/incident.dart';

/// Result of attempting to capture or upload incident photos.
class PhotoPickResult {
  const PhotoPickResult({
    this.photos = const <IncidentPhoto>[],
    this.errorMessage,
  });

  final List<IncidentPhoto> photos;
  final String? errorMessage;
}

/// Cross-platform helper wrapping [ImagePicker] to capture or upload photos.
/// Encodes selected images as compressed base64 so they persist offline on
/// both Android and Web without relying on `dart:io`.
abstract final class PhotoService {
  static const int maxPhotosPerIncident = 5;
  static const int _maxBytesPerPhoto = 900 * 1024; // ~900 KB limit for local storage

  static final ImagePicker _picker = ImagePicker();

  static Future<PhotoPickResult> captureFromCamera() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 70,
      );
      if (file == null) return const PhotoPickResult();
      return await _encodeFiles(<XFile>[file]);
    } catch (_) {
      return const PhotoPickResult(
        errorMessage: 'Camera is unavailable or permission was denied.',
      );
    }
  }

  static Future<PhotoPickResult> pickFromGallery({
    required int remainingSlots,
  }) async {
    if (remainingSlots <= 0) {
      return const PhotoPickResult(
        errorMessage: 'Maximum of $maxPhotosPerIncident photos reached.',
      );
    }
    try {
      if (remainingSlots == 1) {
        final XFile? file = await _picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1024,
          maxHeight: 1024,
          imageQuality: 70,
        );
        if (file == null) return const PhotoPickResult();
        return await _encodeFiles(<XFile>[file]);
      }
      final List<XFile> files = await _picker.pickMultiImage(
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 70,
        limit: remainingSlots,
      );
      if (files.isEmpty) return const PhotoPickResult();
      final selected = files.take(remainingSlots).toList();
      return await _encodeFiles(selected);
    } catch (_) {
      return const PhotoPickResult(
        errorMessage: 'Could not open gallery. Please check permissions.',
      );
    }
  }

  static Future<PhotoPickResult> _encodeFiles(List<XFile> files) async {
    final encoded = <IncidentPhoto>[];
    var skippedOversized = 0;

    for (final file in files) {
      final bytes = await file.readAsBytes();
      if (bytes.length > _maxBytesPerPhoto) {
        skippedOversized++;
        continue;
      }
      encoded.add(
        IncidentPhoto(
          name: file.name.isNotEmpty ? file.name : 'incident_photo.jpg',
          base64Data: base64Encode(bytes),
        ),
      );
    }

    if (skippedOversized > 0) {
      return PhotoPickResult(
        photos: encoded,
        errorMessage:
            '$skippedOversized image${skippedOversized == 1 ? ' was' : 's were'} too large and skipped (max ~900 KB each).',
      );
    }

    return PhotoPickResult(photos: encoded);
  }
}
