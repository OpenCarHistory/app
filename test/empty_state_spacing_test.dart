import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opencarhistory/registration_guide.dart';

import 'car_test.dart' show openCatalog, sample;

void main() {
  for (final width in [320.0, 390.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'Empty-state guide button and count line stay separated at ${width.toInt()} px and ${(scale * 100).toInt()}% text',
        (tester) async {
          await tester.binding.setSurfaceSize(Size(width, 844));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

          await openCatalog(tester, [sample]);
          await tester.enterText(find.byType(TextField), 'ZZZ');
          await tester.pumpAndSettle();

          final list = find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first;
          final button = find.byType(RegistrationGuideButton);
          final message = find.text(
            '0 candidat · essaie une autre recherche ou retire les filtres.',
          );

          await tester.scrollUntilVisible(button, 80, scrollable: list);
          await Scrollable.ensureVisible(
            tester.element(button),
            alignment: 0.3,
          );
          await tester.pumpAndSettle();

          final buttonRect = tester.getRect(button);
          final messageRect = tester.getRect(message);

          expect(buttonRect.left, greaterThanOrEqualTo(0));
          expect(buttonRect.right, lessThanOrEqualTo(width));
          expect(messageRect.left, greaterThanOrEqualTo(0));
          expect(messageRect.right, lessThanOrEqualTo(width));
          expect(messageRect.top - buttonRect.bottom, greaterThanOrEqualTo(12));
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
