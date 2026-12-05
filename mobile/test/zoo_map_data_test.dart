import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/map/zoo_map_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled zoo map loads with an outline around every path', () async {
    final map = await ZooMapData.load(rootBundle);

    expect(map.boundary.length, greaterThan(3));
    expect(map.paths, isNotEmpty);
    for (final path in map.paths) {
      for (final point in path) {
        expect(map.bounds.contains(point), isTrue);
      }
    }
  });
}
