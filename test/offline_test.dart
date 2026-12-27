import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/offline.dart';

void main() {
  testWidgets(
    '320 px à 200 % · préparer, conserver après erreur, purger sur confirmation',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 710));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      var state = 'absent';
      final calls = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: OfflinePage(
            run: (action) async {
              calls.add(action);
              if (action == 'prepare') {
                if (state == 'ready') throw StateError('Interruption simulée');
                state = 'ready';
              }
              if (action == 'purge') state = 'absent';
              return state;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(String label) async {
        final item = find.text(label);
        await tester.ensureVisible(item);
        await tester.pumpAndSettle();
        await tester.tap(item);
        await tester.pumpAndSettle();
      }

      expect(calls, ['status']);
      expect(find.textContaining('Mars 2015 et 2014'), findsOneWidget);
      await tap('Préparer hors ligne');
      expect(find.textContaining('Prêt hors ligne'), findsOneWidget);
      await tap('Rechercher une mise à jour');
      expect(find.textContaining('interrompue'), findsOneWidget);
      expect(find.textContaining('Prêt hors ligne'), findsOneWidget);
      await tap('Supprimer la copie publique');
      await tap('Annuler');
      expect(calls, isNot(contains('purge')));
      await tap('Supprimer la copie publique');
      await tap('Supprimer');
      expect(calls.last, 'purge');
      expect(find.textContaining('Pas de copie'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Stockage indisponible, copie évincée et nouvelle édition en attente',
    (tester) async {
      var status = 'unsupported';
      await tester.pumpWidget(
        MaterialApp(home: OfflinePage(run: (_) async => status)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('indisponible'), findsOneWidget);
      for (final value in ['incomplete:catalogue ADEME', 'waiting']) {
        status = value;
        await tester.tap(find.text('Vérifier la disponibilité'));
        await tester.pumpAndSettle();
        if (value.startsWith('incomplete')) {
          expect(
            find.textContaining('Éléments manquants · catalogue ADEME'),
            findsOneWidget,
          );
        }
        expect(
          find.textContaining(
            value == 'waiting' ? 'Mise à jour prête' : 'Réparer la copie',
          ),
          findsOneWidget,
        );
      }
      expect(tester.takeException(), isNull);
    },
  );
}
