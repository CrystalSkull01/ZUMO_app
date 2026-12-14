import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile/main.dart';
import 'package:mobile/map/animal_art.dart';
import 'package:mobile/map/location_sheet.dart';
import 'package:mobile/map/location_type.dart';
import 'package:mobile/map/map_location.dart';

MapLocation _place(String name, [LocationType type = LocationType.enclosure]) =>
    MapLocation(
      id: 1,
      name: name,
      type: type,
      position: const LatLng(6.8565, 79.874),
    );

void main() {
  group('animalFor', () {
    test('picks the animal from the name', () {
      expect(animalFor(_place('Bengal Tiger')), '🐅');
      expect(animalFor(_place('African lion')), '🦁');
      expect(animalFor(_place('Sloth bear')), '🐻');
      expect(animalFor(_place('Purple faced leaf monkey')), '🐒');
      expect(animalFor(_place('Blue-and-yellow macaw / Scarlet macaw')), '🦜');
    });

    test('prefers the more specific word', () {
      expect(animalFor(_place('Jungle cat')), '🐈');
      expect(animalFor(_place('White bellied sea eagle')), '🦅');
    });

    test('uses a paw print for an animal place it does not know', () {
      expect(animalFor(_place('Mystery enclosure')), '🐾');
    });

    test('draws nothing for places that are not animals', () {
      expect(animalFor(_place('Sitting area', LocationType.restArea)), isNull);
      expect(animalFor(_place('Zoo exit', LocationType.exit)), isNull);
    });
  });

  testWidgets('the sheet shows the animal on a turntable you can turn', (
    tester,
  ) async {
    await tester.pumpWidget(
      ZumoApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showLocationSheet(context, _place('Elephant')),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('🐘'), findsOneWidget);
    expect(find.text('Drag to turn'), findsOneWidget);

    await tester.drag(find.byType(AnimalStage), const Offset(150, 0));
    await tester.pumpAndSettle(); // eases back to face the visitor
    expect(find.text('🐘'), findsOneWidget);
  });
}
