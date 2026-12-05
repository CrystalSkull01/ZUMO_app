import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Where the visitor is, and how sure the phone is about it.
class UserPosition {
  const UserPosition(this.point, {this.accuracyMeters = 0});

  final LatLng point;
  final double accuracyMeters;
}

enum LocationAccess {
  granted,

  /// Location (GPS) is switched off on the phone.
  serviceOff,

  /// The visitor said no; we can ask again.
  denied,

  /// The visitor said "don't ask again"; only system settings can fix it.
  deniedForever,
}

/// Supplies the visitor's position. Tests pass a fake.
abstract class LocationSource {
  Future<LocationAccess> requestAccess();
  Stream<UserPosition> positions();

  /// Opens the screen that can fix [access].
  Future<void> openSettings(LocationAccess access);
}

class DeviceLocationSource implements LocationSource {
  const DeviceLocationSource();

  @override
  Future<LocationAccess> requestAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationAccess.serviceOff;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return switch (permission) {
      LocationPermission.always ||
      LocationPermission.whileInUse => LocationAccess.granted,
      LocationPermission.deniedForever => LocationAccess.deniedForever,
      _ => LocationAccess.denied,
    };
  }

  @override
  Stream<UserPosition> positions() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 2, // metres; ignore tiny jitter
      ),
    ).map(
      (p) => UserPosition(
        LatLng(p.latitude, p.longitude),
        accuracyMeters: p.accuracy,
      ),
    );
  }

  @override
  Future<void> openSettings(LocationAccess access) async {
    if (access == LocationAccess.serviceOff) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }
}
