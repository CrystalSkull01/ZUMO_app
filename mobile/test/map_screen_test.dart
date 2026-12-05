import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:mobile/main.dart';
import 'package:mobile/map/location_sheet.dart';
import 'package:mobile/map/map_api.dart';
import 'package:mobile/map/map_screen.dart';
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

Future<void> _pump(WidgetTester tester, MapApi api) async {
  await tester.pumpWidget(
    ZumoApp(
      home: MapScreen(api: api, zooMap: _zoo, showTiles: false),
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
}
