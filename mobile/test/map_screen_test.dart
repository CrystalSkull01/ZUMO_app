import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:latlong2/latlong.dart';
import 'package:mobile/main.dart';
import 'package:mobile/map/location_sheet.dart';
import 'package:mobile/map/map_api.dart';
import 'package:mobile/map/map_screen.dart';
import 'package:mobile/map/user_location.dart';
import 'package:mobile/map/zoo_map_data.dart';

const _json =
    '[{"id":1,"name":"Main Entrance","type":"ENTRANCE",'
    '"latitude":6.856,"longitude":79.8735,"description":"Ticket counter"},'
    '{"id":2,"name":"Food Court","type":"FOOD",'
    '"latitude":6.8565,"longitude":79.874,"description":"Snacks"}]';

MapApi _api(Future<http.Response> Function(http.Request) handler) =>
    MapApi(client: MockClient(handler), baseUrl: 'http://x');

final _zoo = ZooMapData.fromJson({
  'boundary': [
    [6.855, 79.872],
    [6.855, 79.876],
    [6.858, 79.876],
    [6.858, 79.872],
  ],
  'paths': [
    [
      [6.856, 79.873],
      [6.857, 79.875],
    ],
  ],
});

class _FakeLocation implements LocationSource {
  _FakeLocation([this.access = LocationAccess.granted]);

  final LocationAccess access;
  final controller = StreamController<UserPosition>.broadcast();
  LocationAccess? openedSettingsFor;

  @override
  Future<LocationAccess> requestAccess() async => access;

  @override
  Stream<UserPosition> positions() => controller.stream;

  @override
  Future<void> openSettings(LocationAccess a) async => openedSettingsFor = a;
}

Future<void> _pump(
  WidgetTester tester,
  MapApi api, {
  LocationSource? location,
}) async {
  await tester.pumpWidget(
    ZumoApp(
      home: MapScreen(
        api: api,
        zooMap: _zoo,
        locationSource: location ?? _FakeLocation(),
        showTiles: false,
        animate: false,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows a pin for each location', (tester) async {
    await _pump(tester, _api((_) async => http.Response(_json, 200)));

    expect(find.bySemanticsLabel('Main Entrance'), findsOneWidget);
    expect(find.bySemanticsLabel('Food Court'), findsOneWidget);
  });

  testWidgets('tapping a pin shows its details', (tester) async {
    await _pump(tester, _api((_) async => http.Response(_json, 200)));

    await tester.tap(find.bySemanticsLabel('Main Entrance'));
    await tester.pumpAndSettle();

    expect(find.text('Ticket counter'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(LocationSheet),
        matching: find.text('Entrance'),
      ),
      findsOneWidget,
    );
    expect(find.text('Position not yet verified'), findsOneWidget);
  });

  testWidgets('filter chips hide other location types', (tester) async {
    await _pump(tester, _api((_) async => http.Response(_json, 200)));

    await tester.tap(find.widgetWithText(FilterChip, 'Food'));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Food Court'), findsOneWidget);
    expect(find.bySemanticsLabel('Main Entrance'), findsNothing);

    await tester.tap(find.widgetWithText(FilterChip, 'All'));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Main Entrance'), findsOneWidget);
  });

  testWidgets('search shows only matching places', (tester) async {
    await _pump(tester, _api((_) async => http.Response(_json, 200)));

    await tester.enterText(find.byType(TextField), 'food');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Food Court'), findsOneWidget);
    expect(find.bySemanticsLabel('Main Entrance'), findsNothing);

    await tester.enterText(find.byType(TextField), 'dragon');
    await tester.pumpAndSettle();
    expect(find.text('No places match your search.'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Main Entrance'), findsOneWidget);
  });

  testWidgets('shows retry banner when loading fails', (tester) async {
    var calls = 0;
    await _pump(
      tester,
      _api((_) async {
        calls++;
        return calls == 1
            ? http.Response('down', 500)
            : http.Response(_json, 200);
      }),
    );

    expect(find.text('Could not load zoo locations.'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Could not load zoo locations.'), findsNothing);
    expect(find.bySemanticsLabel('Food Court'), findsOneWidget);
  });

  testWidgets('shows the visitor on the map when inside the zoo', (
    tester,
  ) async {
    final location = _FakeLocation();
    await _pump(
      tester,
      _api((_) async => http.Response(_json, 200)),
      location: location,
    );

    expect(find.bySemanticsLabel('You are here'), findsNothing);

    location.controller.add(
      const UserPosition(LatLng(6.8565, 79.874), accuracyMeters: 8),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('You are here'), findsOneWidget);

    await tester.tap(find.byTooltip('Show my location'));
    await tester.pumpAndSettle();
    expect(find.text("The tiger can't find you!"), findsNothing);
  });

  testWidgets('waits for the first GPS fix, then shows the visitor', (
    tester,
  ) async {
    final location = _FakeLocation();
    await _pump(
      tester,
      _api((_) async => http.Response(_json, 200)),
      location: location,
    );

    await tester.tap(find.byTooltip('Show my location'));
    await tester.pump();
    expect(find.text('Finding your location…'), findsOneWidget);

    location.controller.add(const UserPosition(LatLng(6.8565, 79.874)));
    await tester.pumpAndSettle();
    expect(find.text('Finding your location…'), findsNothing);
    expect(find.bySemanticsLabel('You are here'), findsOneWidget);
  });

  testWidgets('says so when the visitor is away from the zoo', (tester) async {
    final location = _FakeLocation();
    await _pump(
      tester,
      _api((_) async => http.Response(_json, 200)),
      location: location,
    );

    location.controller.add(const UserPosition(LatLng(6.93, 79.85))); // Colombo
    await tester.pumpAndSettle();

    expect(find.text("The tiger can't find you!"), findsOneWidget);
    await tester.tap(find.text('On my way!'));
    await tester.pumpAndSettle();
    expect(find.text("The tiger can't find you!"), findsNothing);

    await tester.tap(find.byTooltip('Show my location'));
    await tester.pumpAndSettle();
    expect(find.text("The tiger can't find you!"), findsOneWidget);
  });

  testWidgets('locate-me before the first fix shows the tiger only once', (
    tester,
  ) async {
    final location = _FakeLocation();
    await _pump(
      tester,
      _api((_) async => http.Response(_json, 200)),
      location: location,
    );

    await tester.tap(find.byTooltip('Show my location'));
    await tester.pump();
    location.controller.add(const UserPosition(LatLng(6.93, 79.85))); // Colombo
    await tester.pumpAndSettle();

    expect(find.text("The tiger can't find you!"), findsOneWidget);
  });

  testWidgets('welcomes the visitor when they walk into the zoo', (
    tester,
  ) async {
    final location = _FakeLocation();
    await _pump(
      tester,
      _api((_) async => http.Response(_json, 200)),
      location: location,
    );

    Future<void> fix(double lat, double lon) async {
      location.controller.add(
        UserPosition(LatLng(lat, lon), accuracyMeters: 8),
      );
      await tester.pumpAndSettle();
    }

    await fix(6.8540, 79.874); // outside the gate
    await tester.tap(find.text('On my way!')); // close the tiger message
    await tester.pumpAndSettle();
    await fix(6.8565, 79.874); // inside
    await fix(6.8566, 79.874); // still inside: confirmed
    expect(find.text('Welcome to Dehiwala Zoo!'), findsOneWidget);

    await tester.tap(find.text('Start exploring'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Dehiwala Zoo!'), findsNothing);

    await fix(6.8567, 79.874); // walking around inside: no new message
    expect(find.text('Welcome to Dehiwala Zoo!'), findsNothing);
  });

  testWidgets('offers settings when location is blocked', (tester) async {
    final location = _FakeLocation(LocationAccess.deniedForever);
    await _pump(
      tester,
      _api((_) async => http.Response(_json, 200)),
      location: location,
    );

    await tester.tap(find.byTooltip('Show my location'));
    await tester.pumpAndSettle();
    expect(
      find.text('Allow location access to see where you are.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Settings'));
    expect(location.openedSettingsFor, LocationAccess.deniedForever);
  });
}
