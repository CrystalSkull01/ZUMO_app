import 'package:dehiwala_zoo_app/repositories/map_repository.dart';
import 'package:flutter_test/flutter_test.dart';

const _waypoints =
    '[{"id":"WP001","name":"Ostrich","latitude":6.8,"longitude":79.8,"category":"animal","nameVerified":false,"needsReview":true,"reviewNote":"Check name"}]';
const _routes =
    '{"type":"FeatureCollection","features":[{"type":"Feature","properties":{},"geometry":{"type":"LineString","coordinates":[[79.8,6.8,20],[79.81,6.81,21]]}}]}';

void main() {
  test('loads waypoints and routes from the bundled assets', () async {
    final repository = MapRepository(
      assetLoader: (path) async =>
          path == MapRepository.waypointsAsset ? _waypoints : _routes,
    );

    final data = await repository.loadMapData();

    expect(data.waypoints.single.id, 'WP001');
    expect(data.waypoints.single.nameVerified, isFalse);
    expect(data.waypoints.single.needsReview, isTrue);
    expect(data.waypoints.single.reviewNote, 'Check name');
    expect(data.routes.single, hasLength(2));
    expect(data.routes.single.first.latitude, 6.8);
    expect(data.routes.single.first.longitude, 79.8);
  });

  test('loads the real bundled map data', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final data = await MapRepository().loadMapData();

    expect(data.waypoints, isNotEmpty);
    expect(data.routes, isNotEmpty);
  });
}
