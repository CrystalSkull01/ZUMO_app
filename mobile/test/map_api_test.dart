import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:mobile/map/location_type.dart';
import 'package:mobile/map/map_api.dart';

void main() {
  test('parses locations from the backend', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/map/locations');
      return http.Response(
        '[{"id":1,"name":"Main Entrance","type":"ENTRANCE",'
        '"latitude":6.856,"longitude":79.8735,"description":"Gate",'
        '"imageUrl":null,"verified":false},'
        '{"id":2,"name":"Bench","type":"REST_AREA",'
        '"latitude":6.857,"longitude":79.874}]',
        200,
      );
    });

    final locations = await MapApi(
      client: client,
      baseUrl: 'http://x',
    ).fetchLocations();

    expect(locations, hasLength(2));
    expect(locations.first.name, 'Main Entrance');
    expect(locations.first.type, LocationType.entrance);
    expect(locations.first.position.latitude, 6.856);
    expect(locations.last.type, LocationType.restArea);
  });

  test('throws on server error', () async {
    final client = MockClient((_) async => http.Response('oops', 500));
    expect(
      MapApi(client: client, baseUrl: 'http://x').fetchLocations(),
      throwsA(isA<MapApiException>()),
    );
  });

  test('unknown type falls back to other', () {
    expect(LocationType.fromApi('SHOP'), LocationType.other);
  });
}
