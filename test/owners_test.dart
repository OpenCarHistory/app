import 'package:flutter_test/flutter_test.dart';
import 'package:opencarhistory/checklist.dart';
import 'package:opencarhistory/history.dart';
import 'package:opencarhistory/mileage.dart';
import 'package:opencarhistory/purchase.dart';

void main() {
  late PurchaseFile file;
  setUp(() => file = PurchaseFile('Voiture A'));

  HistoryFact count(
    int? owners, {
    int? day = 5,
    int seen = 8,
    bool confirmed = true,
  }) => HistoryFact(
    kind: HistoryKind.owners,
    day: day == null ? null : DateTime.utc(2024, 4, day),
    consulted: DateTime.utc(2024, 4, seen),
    owners: owners,
    confirmed: confirmed,
  );

  List<Check> checks(Category category) {
    final data = file.timeline();
    return Checklist(data, MileageReport(data)).groups[category]!;
  }

  String summary() => [
    for (final section in file.summary(DateTime.utc(2024, 4, 10)).sections)
      for (final line in section.lines) '${line.title} ${line.detail}',
  ].join('\n');

  test(
    'Deux nombres différents à la même date, dans les deux ordres de saisie',
    () {
      final two = count(2);
      final three = count(3, seen: 6);
      for (final pair in [
        [two, three],
        [three, two],
      ]) {
        file.history
          ..clear()
          ..addAll([...pair, two]);
        final conflict = checks(Category.conflict).single;
        expect(conflict.action, contains('chaque rapport'));
        expect(
          'Nombre de propriétaires indiqué · 2'.allMatches(conflict.reason),
          hasLength(1),
        );
        expect(
          conflict.reason,
          contains('Nombre de propriétaires indiqué · 3'),
        );
        expect(conflict.reason, contains('Date du constat · 05/04/2024'));
        expect(conflict.reason, contains('Consultation · 06/04/2024'));
        expect(conflict.reason, contains('Consultation · 08/04/2024'));
        expect(summary(), contains('1 écart à clarifier'));
        expect(summary(), contains(conflict.reason));
        expect(checks(Category.documented), hasLength(3));
      }
    },
  );

  test('Une date ou un nombre inconnu et une lecture non confirmée restent à préciser', () {
    file.history.addAll([
      count(2),
      count(null),
      count(3, day: null),
      count(4, confirmed: false),
    ]);
    expect(checks(Category.conflict), isEmpty);
    final requests = checks(Category.request)
        .where((c) => c.reason.contains('Nombre de propriétaires'))
        .toList();
    expect(requests, hasLength(3));
    expect(
      requests.any(
        (c) => c.reason.contains('inconnu') && c.action.contains('nombre'),
      ),
      isTrue,
    );
    expect(
      requests.any((c) => c.reason.contains('Date du constat · inconnue')),
      isTrue,
    );
    expect(
      requests.any(
        (c) =>
            c.reason.contains('Transcription à vérifier') &&
            c.reason.contains('indiqué · 4'),
      ),
      isTrue,
    );
    expect(
      checks(Category.documented).any((c) => c.reason.contains('indiqué · 4')),
      isFalse,
    );
  });

  test(
    'Même consultation, jours distincts, changements de titulaire et doublons',
    () {
      file.history.addAll([
        count(3, day: 4),
        count(2),
        count(2, seen: 6),
        HistoryFact(
          kind: HistoryKind.transfer,
          confirmed: true,
          day: DateTime.utc(2024, 4, 5),
        ),
      ]);
      expect(checks(Category.conflict), isEmpty);
      expect(
        checks(Category.request).any((c) => c.reason.contains('propriétaires')),
        isFalse,
      );
      expect(summary(), contains('Changement de titulaire'));
    },
  );

  test('Correction et retrait limités au jour concerné, opposition toujours visible', () {
    file.history.addAll([
      count(2),
      count(3),
      count(2, day: 4),
      count(3, day: 4),
      HistoryFact(
        kind: HistoryKind.situation,
        day: DateTime.utc(2024, 4, 5),
        confirmed: true,
        situation: AdministrativeNote.opposition,
      ),
    ]);
    expect(summary(), contains('2 écarts à clarifier'));
    file.history[1] = count(2);
    expect(checks(Category.conflict).single.reason, contains('04/04/2024'));
    file.history.removeAt(3);
    expect(summary(), contains('0 écart à clarifier'));
    expect(summary(), contains('situation actualisée'));
    expect(summary(), contains('fournir le dernier PV'));
  });
}
