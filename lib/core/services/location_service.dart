import 'package:flutter/services.dart';

class LocationFix {
  final double latitude;
  final double longitude;
  final double? accuracyMeters;

  const LocationFix({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
  });

  Map<String, dynamic> toPayload() => {
        'latitude': latitude,
        'longitude': longitude,
        if (accuracyMeters != null) 'accuracyMeters': accuracyMeters,
      };
}

class LocationServiceException implements Exception {
  final String code;
  final String message;

  const LocationServiceException(this.code, this.message);

  @override
  String toString() => message;
}

class LocationService {
  static const MethodChannel _channel = MethodChannel('com.ruvexi/location');

  /// Optional override hook used by unit/widget tests to stub GPS fixes.
  static Future<LocationFix> Function()? overrideGetCurrentLocation;

  static Future<LocationFix> getCurrentLocation() async {
    final overrideFn = overrideGetCurrentLocation;
    if (overrideFn != null) {
      return overrideFn();
    }
    try {
      final raw = await _channel.invokeMethod<dynamic>('getCurrentLocation');
      if (raw is! Map) {
        throw const LocationServiceException(
          'INVALID_FIX',
          'Device returned an invalid location fix.',
        );
      }
      final lat = (raw['latitude'] is num) ? (raw['latitude'] as num).toDouble() : null;
      final lng = (raw['longitude'] is num) ? (raw['longitude'] as num).toDouble() : null;
      final acc = (raw['accuracyMeters'] is num) ? (raw['accuracyMeters'] as num).toDouble() : null;
      if (lat == null || lng == null) {
        throw const LocationServiceException(
          'INVALID_FIX',
          'Device GPS coordinates were incomplete.',
        );
      }
      return LocationFix(
        latitude: lat,
        longitude: lng,
        accuracyMeters: acc,
      );
    } on MissingPluginException {
      throw const LocationServiceException(
        'UNSUPPORTED',
        'GPS location is not available on this platform build.',
      );
    } on PlatformException catch (e) {
      throw LocationServiceException(
        e.code,
        e.message?.isNotEmpty == true
            ? e.message!
            : 'Unable to read device GPS location.',
      );
    }
  }
}
