import 'dart:io';

import 'package:budget_simple/pages/whats_new.dart';
import 'package:budget_simple/struct/database_global.dart' as globals;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('opens once per version and fits a small screen', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'whatsNewSeen': '0.2.0'});
    globals.sharedPreferences = await SharedPreferences.getInstance();
    globals.language = 'es';
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      context = c;
      return const Scaffold();
    })));
    showWhatsNewOnce(context);
    await tester.pumpAndSettle();
    expect(find.text('Novedades de la $whatsNewVersion'), findsOneWidget);
    await tester.tap(find.text('Entendido'));
    await tester.pumpAndSettle();
    showWhatsNewOnce(context);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    globals.language = 'en';
    showWhatsNew(context);
    await tester.pumpAndSettle();
    expect(find.text("What's new in $whatsNewVersion"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('notes, changelog and app version match', () {
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('version: $whatsNewVersion+'));
    expect(File('../CHANGELOG.md').readAsStringSync(),
        contains('## [$whatsNewVersion]'));
  });
}
