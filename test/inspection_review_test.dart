import 'package:flutter_test/flutter_test.dart';
import 'package:opencarhistory/checklist.dart';
import 'package:opencarhistory/inspection.dart';
import 'package:opencarhistory/mileage.dart';
import 'package:opencarhistory/purchase.dart';

void main() {
  final day = DateTime.utc(2024, 4, 12);
  final favorable = Inspection(
    source: InspectionSource.report,
    day: day,
    verdict: Verdict.favorable,
  );
  late PurchaseFile file;
  late InspectionLog log;
  setUp(() {
    file = PurchaseFile('A');
    log = file.inspections;
  });

  String summary() => [
    for (final section in file.summary(day).sections)
      for (final line in section.lines) '${line.title} ${line.detail}',
  ].join('\n');

  List<Check> items(Category group) {
    final timeline = file.timeline();
    return Checklist(timeline, MileageReport(timeline)).groups[group]!;
  }

  test('Un résultat défavorable déclaré sans date empêche de conclure sur le dernier PV', () {
    log.requireFavorable = true;
    for (final verdict in [
      Verdict.unfavorable,
      Verdict.major,
      Verdict.critical,
    ]) {
      final claim = Inspection(
        source: InspectionSource.declaration,
        verdict: verdict,
      );
      for (final pair in [
        [claim, favorable],
        [favorable, claim],
      ]) {
        log.entries
          ..clear()
          ..addAll(pair);
        expect(log.status, InspectionStatus.uncertain);
        expect(log.latestReports.single, favorable);
        expect(
          items(Category.conflict).single.reason,
          contains('Déclaration · Date inconnue · ${verdict.label}'),
        );
        expect(
          items(Category.conflict).single.reason,
          contains('PV consulté · 12/04/2024'),
        );
        expect(summary(), contains('À clarifier'));
        expect(summary(), isNot(contains('Critère satisfait')));
      }
    }
  });

  test('Dater la contre-visite puis la retirer recalcule uniquement la vérification concernée', () {
    Inspection pending(DateTime? date) => Inspection(
      source: InspectionSource.declaration,
      day: date,
      followUp: FollowUp.required,
    );
    log.requireFavorable = true;
    log.entries.addAll([favorable, pending(null)]);
    expect(log.status, InspectionStatus.uncertain);
    expect(items(Category.conflict).single.reason, contains('À effectuer'));
    log.entries.last = pending(DateTime.utc(2024, 4, 10));
    expect(log.status, InspectionStatus.satisfied);
    expect(items(Category.conflict), isEmpty);
    expect(summary(), contains('Critère satisfait'));
    log.entries.last = pending(DateTime.utc(2024, 4, 13));
    expect(log.status, InspectionStatus.uncertain);
    log.entries.removeLast();
    expect(log.status, InspectionStatus.satisfied);
    expect(summary(), contains('partager le rapport HistoVec'));
  });

  test('Un CT simplement annoncé ne supplante pas un PV consulté', () {
    log.entries.add(const Inspection(source: InspectionSource.declaration));
    expect(log.status, InspectionStatus.missing);
    log.entries.add(favorable);
    expect(log.status, InspectionStatus.satisfied);
    log.entries.add(
      const Inspection(
        source: InspectionSource.declaration,
        verdict: Verdict.favorable,
      ),
    );
    expect(log.status, InspectionStatus.satisfied);
  });

  test('Une contre-visite déclarée le même jour garde sa propre source dans les demandes', () {
    log.entries.addAll([
      favorable,
      Inspection(
        source: InspectionSource.declaration,
        day: day,
        followUp: FollowUp.required,
      ),
    ]);
    expect(log.status, InspectionStatus.pending);
    final request = items(Category.request)
        .singleWhere((e) => e.action.contains('contre-visite'));
    expect(request.reason, contains('PV consulté · 12/04/2024'));
    expect(request.reason, contains('Déclaration · 12/04/2024'));
    expect(request.reason, contains('Contre-visite · À effectuer'));
  });

  test('Aucun verdict sur un critère personnel désactivé dans la synthèse', () {
    log.entries.add(
      Inspection(
        source: InspectionSource.report,
        day: day,
        verdict: Verdict.critical,
      ),
    );
    expect(summary(), contains('Dernier PV défavorable'));
    expect(summary(), contains('Quelles suites'));
    expect(summary(), isNot(contains('PV après contre-visite')));
    expect(summary(), isNot(contains('Critère non satisfait')));
    log.requireFavorable = true;
    expect(summary(), contains('Critère non satisfait'));
    log.entries[0] = favorable;
    expect(summary(), contains('Critère satisfait'));
    log.requireFavorable = false;
    expect(summary(), contains('Dernier PV favorable'));
    expect(summary(), isNot(contains('Critère satisfait')));
  });
}
