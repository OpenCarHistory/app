import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/seller_request.dart';

void main() {
  testWidgets(
    'Copie volontaire du seul texte modifié et fermeture sans sauvegarde',
    (tester) async {
      final writes = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            writes.add(call.arguments['text'] as String);
          }
          return null;
        },
      );
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: SellerRequestButton())),
      );
      final action = find.text('Demander les documents');
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(writes, isEmpty);
      expect(defaultMessage, contains('HistoVec'));
      expect(defaultMessage, contains('contrôle technique'));
      expect(defaultMessage, contains('entretien'));
      expect(defaultMessage, isNot(contains('https://')));
      final field = find.byType(TextField);
      final copy = find.text('Copier le message');
      await tester.enterText(field, '  ');
      await tester.pumpAndSettle();
      await tester.ensureVisible(copy);
      await tester.tap(copy);
      expect(writes, isEmpty);
      await tester.enterText(field, 'Demande fictive modifiée');
      await tester.pumpAndSettle();
      await tester.ensureVisible(copy);
      await tester.pumpAndSettle();
      await tester.tap(copy);
      await tester.pumpAndSettle();
      expect(writes, ['Demande fictive modifiée']);
      expect(find.textContaining('Aucun envoi'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, defaultMessage);
      expect(writes, hasLength(1));
    },
  );

  testWidgets('Copie refusée, absence de rapport et guide public à 320 px', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          throw PlatformException(code: 'copy_fail');
        }
        return null;
      },
    );
    await tester.pumpWidget(const MaterialApp(home: SellerRequest()));
    final copy = find.text('Copier le message');
    await tester.ensureVisible(copy);
    await tester.pumpAndSettle();
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect(find.textContaining('Copie indisponible'), findsOneWidget);
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    expect(controller.selection.textInside(controller.text), defaultMessage);
    expect(find.textContaining('reste à vérifier'), findsOneWidget);
    expect(find.textContaining('absence d’accident'), findsOneWidget);
    final link = find.text('Guide acheteur HistoVec');
    await tester.ensureVisible(link);
    await tester.pumpAndSettle();
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(
      find.text('https://histovec.interieur.gouv.fr/histovec/acheteur'),
      findsOneWidget,
    );
  });

  testWidgets(
    'Without a report, the page explains why and draws no conclusion',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: SellerRequest()));
      expect(
        find.text('Si le vendeur ne partage pas HistoVec'),
        findsOneWidget,
      );
      // Only the certificate holder creates the report; some cars are not covered.
      expect(
        find.textContaining('titulaire de la carte grise'),
        findsOneWidget,
      );
      expect(find.textContaining('immatriculation provisoire'), findsOneWidget);
      expect(find.textContaining('ne prouve rien'), findsOneWidget);
      expect(find.textContaining('autres pièces'), findsOneWidget);
    },
  );

  testWidgets('Accidents listed by HistoVec are not a full history at 320 px', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: SellerRequest()));
    expect(find.text('Accidents et HistoVec'), findsOneWidget);
    expect(find.textContaining('peut être incomplet'), findsOneWidget);
    expect(find.textContaining('réparation contrôlée'), findsOneWidget);
    expect(find.textContaining('rapport d’expertise'), findsOneWidget);
    expect(
      find.textContaining('ne prouve pas l’absence d’accident'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
