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

    test('says the visitor is outside on the first fix, once', () {
      expect(gate.update(_out), GateEvent.outside);
      expect(gate.update(_out), isNull);
    });

    test('reports walking in once two fixes agree', () {
      gate.update(_out);
      expect(gate.update(_in), isNull); // could be a GPS jump
      expect(gate.update(_in), GateEvent.entered); // now it's real
      expect(gate.update(_in), isNull); // only once
    });

    test('says nothing when the app opens already inside', () {
      expect(gate.update(_in), isNull);
      expect(gate.update(_in), isNull);
      expect(gate.inside, isTrue);
    });

    test('ignores a single stray fix', () {
      gate.update(_out);
      expect(gate.update(_in), isNull);
      expect(gate.update(_out), isNull);
      expect(gate.update(_in), isNull);
      expect(gate.inside, isFalse);
    });

    test('ignores inaccurate fixes', () {
      const fuzzyIn = UserPosition(LatLng(6.8565, 79.874), accuracyMeters: 80);
      gate.update(_out);
      expect(gate.update(fuzzyIn), isNull);
      expect(gate.update(fuzzyIn), isNull);
      expect(gate.inside, isFalse);
    });

    test('welcomes again after leaving and coming back', () {
      gate.update(_out);
      gate.update(_in);
      expect(gate.update(_in), GateEvent.entered);
      gate.update(_out);
      expect(gate.update(_out), isNull); // leaving says nothing
      gate.update(_in);
      expect(gate.update(_in), GateEvent.entered);
    });
  });
}
