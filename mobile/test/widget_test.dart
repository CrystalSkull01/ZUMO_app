import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/main.dart';

void main() {
  testWidgets('app starts', (tester) async {
    await tester.pumpWidget(const ZumoApp(home: Text('home')));
    expect(find.text('home'), findsOneWidget);
  });
}
