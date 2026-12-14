import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile/map/user_location.dart';
import 'package:mobile/map/zoo_gate.dart';

// A square zoo: latitude 6.855–6.858, longitude 79.872–79.876.
const _square = [
  LatLng(6.855, 79.872),
  LatLng(6.855, 79.876),
  LatLng(6.858, 79.876),
  LatLng(6.858, 79.872),
];

const _in = UserPosition(LatLng(6.8565, 79.874), accuracyMeters: 8);
const _out = UserPosition(LatLng(6.8540, 79.874), accuracyMeters: 8);

void main() {
  group('insidePolygon', () {
    test('tells inside from outside', () {
      expect(insidePolygon(_in.point, _square), isTrue);
      expect(insidePolygon(_out.point, _square), isFalse);
      expect(insidePolygon(const LatLng(6.8565, 79.880), _square), isFalse);
    });
  });

  group('ZooGateWatcher', () {
    late ZooGateWatcher gate;
    setUp(() => gate = ZooGateWatcher(boundary: _square));

    test('reports walking in once two fixes agree', () {
      expect(gate.update(_out), isFalse);
      expect(gate.update(_in), isFalse); // could be a GPS jump
      expect(gate.update(_in), isTrue); // now it's real
      expect(gate.update(_in), isFalse); // only once
    });

    test('does not welcome a visitor who opens the app already inside', () {
      expect(gate.update(_in), isFalse);
      expect(gate.update(_in), isFalse);
      expect(gate.inside, isTrue);
    });

    test('ignores a single stray fix', () {
      gate.update(_out);
      expect(gate.update(_in), isFalse);
      expect(gate.update(_out), isFalse);
      expect(gate.update(_in), isFalse);
      expect(gate.inside, isFalse);
    });

    test('ignores inaccurate fixes', () {
      const fuzzyIn = UserPosition(LatLng(6.8565, 79.874), accuracyMeters: 80);
      gate.update(_out);
      expect(gate.update(fuzzyIn), isFalse);
      expect(gate.update(fuzzyIn), isFalse);
      expect(gate.inside, isFalse);
    });

    test('welcomes again after leaving and coming back', () {
      gate.update(_out);
      gate.update(_in);
      expect(gate.update(_in), isTrue);
      gate.update(_out);
      expect(gate.update(_out), isFalse); // left: no welcome
      gate.update(_in);
      expect(gate.update(_in), isTrue);
    });
  });
}
