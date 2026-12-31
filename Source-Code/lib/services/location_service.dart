import 'package:geolocator/geolocator.dart';

/// Result returned when attempting to capture the device's GPS location.
class LocationResult {
  const LocationResult._({
    this.latitude,
    this.longitude,
    this.accuracyMeters,
    this.errorMessage,
  });

  const LocationResult.ok({
    required double latitude,
    required double longitude,
    double? accuracyMeters,
  }) : this._(
          latitude: latitude,
          longitude: longitude,
          accuracyMeters: accuracyMeters,
        );

  const LocationResult.failure(String message) : this._(errorMessage: message);

  final double? latitude;
  final double? longitude;
  final double? accuracyMeters;
  final String? errorMessage;

  bool get success => latitude != null && longitude != null;

  String get formattedCoordinates => success
      ? '${latitude!.toStringAsFixed(5)}, ${longitude!.toStringAsFixed(5)}'
      : '';
}

/// Cross-platform GPS location helper wrapping [Geolocator].
abstract final class LocationService {
  static Future<LocationResult> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationResult.failure(
          'Location services are turned off. Enable GPS or enter the location manually.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return const LocationResult.failure(
          'Location permission denied. You can still type the location manually.',
        );
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationResult.failure(
          'Location permission permanently denied. Enable it in device settings or enter manually.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );

      return LocationResult.ok(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy,
      );
    } catch (_) {
      return const LocationResult.failure(
        'Unable to detect GPS location right now. Please enter it manually.',
      );
    }
  }
}
