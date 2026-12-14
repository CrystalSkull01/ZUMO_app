import 'package:latlong2/latlong.dart';

import 'user_location.dart';

/// Whether [point] lies inside [polygon] (ray casting). The polygon's last
/// point may or may not repeat its first.
bool insidePolygon(LatLng point, List<LatLng> polygon) {
  var inside = false;
  for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    final a = polygon[i];
    final b = polygon[j];
    final crosses =
        (a.latitude > point.latitude) != (b.latitude > point.latitude);
    if (crosses &&
        point.longitude <
            (b.longitude - a.longitude) *
                    (point.latitude - a.latitude) /
                    (b.latitude - a.latitude) +
                a.longitude) {
      inside = !inside;
    }
  }
  return inside;
}

/// Notices when the visitor walks into the zoo.
///
/// GPS jumps around, especially near walls and trees, so a fix only counts
/// when it is accurate enough, and the visitor only counts as having moved
/// in or out after [confirmFixes] fixes in a row agree.
class ZooGateWatcher {
  ZooGateWatcher({
    required this.boundary,
    this.maxAccuracyMeters = 30,
    this.confirmFixes = 2,
  });

  final List<LatLng> boundary;
  final double maxAccuracyMeters;
  final int confirmFixes;

  /// null until the first usable fix.
  bool? _inside;
  int _disagreeing = 0;

  bool? get inside => _inside;

  /// Feeds one GPS fix. Returns an event only when something worth telling
  /// the visitor happened, otherwise null:
  /// - [GateEvent.outside] on the first usable fix, if it is outside the zoo
  /// - [GateEvent.entered] when the visitor goes from outside to inside
  ///
  /// Opening the app while already inside is not an entry: the watcher has
  /// to see the visitor outside first.
  GateEvent? update(UserPosition position) {
    if (position.accuracyMeters > maxAccuracyMeters) return null;

    final nowInside = insidePolygon(position.point, boundary);
    if (_inside == null) {
      _inside = nowInside;
      return nowInside ? null : GateEvent.outside;
    }
    if (nowInside == _inside) {
      _disagreeing = 0;
      return null;
    }
    if (++_disagreeing < confirmFixes) return null;

    _disagreeing = 0;
    _inside = nowInside;
    return nowInside ? GateEvent.entered : null;
  }
}

enum GateEvent {
  /// The app was opened outside the zoo.
  outside,

  /// The visitor just walked in.
  entered,
}
