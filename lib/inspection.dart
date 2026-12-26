import 'observation_date.dart';

enum InspectionSource {
  declaration('Déclaration'),
  report('PV consulté');

  const InspectionSource(this.label);
  final String label;
}

enum Verdict {
  unknown('Non renseigné'),
  favorable('Favorable'),
  unfavorable('Défavorable'),
  major('Défavorable · majeur'),
  critical('Défavorable · critique');

  const Verdict(this.label);
  final String label;
}

enum FollowUp {
  unspecified('Non précisée'),
  none('Non demandée'),
  required('À effectuer'),
  completed('Effectuée');

  const FollowUp(this.label);
  final String label;
}

enum ReadingUnit {
  km('km'),
  miles('miles'),
  unknown('unité inconnue');

  const ReadingUnit(this.label);
  final String label;
}

class Inspection {
  const Inspection({
    required this.source,
    this.day,
    this.verdict = Verdict.unknown,
    this.followUp = FollowUp.unspecified,
    this.reading,
    this.unit = ReadingUnit.unknown,
  });

  final InspectionSource source;
  final DateTime? day;
  final Verdict verdict;
  final FollowUp followUp;
  final int? reading;
  final ReadingUnit unit;

  String get dateLabel => day == null ? 'Date inconnue' : formatDay(day!);
  String get readingLabel =>
      reading == null ? 'Compteur non renseigné' : '$reading ${unit.label}';
}

enum InspectionStatus {
  missing('En attente · demander le dernier PV.'),
  incomplete('En attente · vérifier le résultat du dernier PV.'),
  uncertain('À clarifier · vérifier les dates et les résultats des contrôles.'),
  pending('En attente · demander le PV après contre-visite.'),
  negative('Critère non satisfait · dernier résultat défavorable.'),
  satisfied('Critère satisfait · dernier PV favorable.');

  const InspectionStatus(this.label);
  final String label;
}

class InspectionLog {
  final entries = <Inspection>[];
  bool requireFavorable = false;

  /// Tous les PV du dernier jour connu, sans départage par ordre de saisie.
  List<Inspection> get latestReports {
    final dated = entries.where(
      (e) => e.source == InspectionSource.report && e.day != null,
    );
    if (dated.isEmpty) return [];
    final latest = dated
        .map((e) => e.day!)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    return dated.where((e) => e.day == latest).toList();
  }

  bool get hasUndatedReport =>
      entries.any((e) => e.source == InspectionSource.report && e.day == null);

  InspectionStatus get status {
    final reports = latestReports;
    if (hasUndatedReport) {
      if (reports.isEmpty &&
          entries.every(
            (e) =>
                e.source != InspectionSource.report ||
                e.verdict == Verdict.unknown,
          )) {
        return InspectionStatus.incomplete;
      }
      return InspectionStatus.uncertain;
    }
    if (reports.isEmpty) return InspectionStatus.missing;
    final day = reports.first.day!;
    final sameDay = entries.where((e) => e.day == day);
    final knownResults = sameDay
        .map((e) => e.verdict)
        .where((v) => v != Verdict.unknown)
        .toSet();
    final followUps = sameDay
        .map((e) => e.followUp)
        .where((v) => v != FollowUp.unspecified)
        .toSet();
    if (knownResults.length > 1 ||
        followUps.length > 1 ||
        entries.any((e) => e.day != null && e.day!.isAfter(day))) {
      return InspectionStatus.uncertain;
    }
    if (reports.any((e) => e.verdict == Verdict.unknown))
      return InspectionStatus.incomplete;
    if (followUps.contains(FollowUp.required)) return InspectionStatus.pending;
    if (reports.first.verdict != Verdict.favorable)
      return InspectionStatus.negative;
    // Sans date, rien ne permet de placer cette déclaration avant le PV.
    // Une simple mention « CT passé » sans résultat ne suffit pas à le contredire.
    if (entries.any(
      (e) =>
          e.source == InspectionSource.declaration &&
          e.day == null &&
          (e.followUp == FollowUp.required ||
              (e.verdict != Verdict.unknown && e.verdict != Verdict.favorable)),
    )) {
      return InspectionStatus.uncertain;
    }
    return InspectionStatus.satisfied;
  }
}
