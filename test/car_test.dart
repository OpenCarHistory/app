import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opencarhistory/car.dart';
import 'package:opencarhistory/main.dart';

void main() {
  test('Recherche, conversion et champs manquants', () {
    final car = Car([
      'RENAULT',
      'MEGANE dCi',
      'ABC',
      'GO',
      '81',
      '1320',
      '1420',
      '',
      '',
      '',
      '',
    ]);
    expect(car.matches(normalize('Mégane diesel').split(' ')), isTrue);
    expect(car.hp!.round(), 110);
    expect(car.hpPerTonne, closeTo(83.43, 0.02));
    expect(car.weight, '1320–1420');
    expect(Car(List.filled(11, '')).hpPerTonne, isNull);
  });
  testWidgets('Conserver la sélection entre deux recherches', (tester) async {
    final rows =
        jsonDecode(File('assets/ademe.json').readAsStringSync()) as List;
    final bytes = utf8.encode(jsonEncode(rows.take(2).toList()));
    rootBundle.evict('assets/ademe.json');
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'flutter/assets',
      (request) async {
        final path = utf8.decode(
          request!.buffer.asUint8List(
            request.offsetInBytes,
            request.lengthInBytes,
          ),
        );
        return path == 'assets/ademe.json' ? ByteData.sublistView(bytes) : null;
      },
    );
    addTearDown(() => rootBundle.evict('assets/ademe.json'));
    await tester.pumpWidget(const MaterialApp(home: Catalog()));
    await tester.pumpAndSettle();
    for (final code in ['M10ALFVP000G340', 'M10ALFVP000U221']) {
      await tester.enterText(find.byType(TextField), code);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CheckboxListTile).first);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Comparer les 2'));
    await tester.pumpAndSettle();
    expect(find.text('Comparatif'), findsOneWidget);
    expect(find.text('147 kW · ≈ 200 ch'), findsOneWidget);
  });
}
