import 'history.dart';
import 'identifier_match.dart';
import 'inspection.dart';
import 'mileage.dart';
import 'timeline.dart';

enum Category {
  conflict('Écart à clarifier'),
  request('À demander'),
  documented('Documenté');

  const Category(this.label);
  final String label;
}

typedef Check = ({String reason, String action});

/// Reconstruit à chaque ouverture ou modification. Aucun score de véhicule.
class Checklist {
  final groups = {for (final c in Category.values) c: <Check>[]};

  void add(Category group, String reason, String action) =>
      groups[group]!.add((reason: reason, action: action));

  Checklist(
    Timeline data,
    MileageReport report, {
    Map<Identifier, MatchResult> matches = const {},
  }) {
    // Une concordance ne prouve pas l’identité du véhicule. Ne transmettre
    // aux questions que le type de comparaison et ce qui reste à vérifier.
    for (final type in Identifier.values) {
      switch (matches[type]) {
        case MatchResult.different:
          add(
            Category.conflict,
            '${type.label} · les deux saisies diffèrent',
            'Relis les deux pièces pour écarter une erreur de saisie. Si l’écart persiste, demande au vendeur de le clarifier.',
          );
        case MatchResult.unknown:
          add(
            Category.request,
            '${type.label} · comparaison impossible',
            'Vérifie le format et les caractères sur chaque pièce. Si une mention est illisible, demande à voir l’original.',
          );
        case MatchResult.same:
        case null:
          break;
      }
    }
    for (final change in report.changes.reversed) {
      if (change.difference < 0) {
        add(
          Category.conflict,
          'Baisse de compteur · ${change.label}\n${evidence(change.before)}\n${evidence(change.after)}',
          'Pouvez-vous vérifier ces deux lectures et fournir un justificatif si le compteur a été remplacé ?',
        );
      }
    }
    for (final group in report.conflicts) {
      add(
        Category.conflict,
        'Lectures différentes le même jour\n${group.map(evidence).join("\n")}',
        'Pouvez-vous confirmer le relevé, la date et l’unité sur chaque pièce ?',
      );
    }
    for (final item in report.replacements) {
      add(
        Category.request,
        'Remplacement du compteur · ${evidence(item)}',
        'Quels étaient la date et les relevés avant et après l’intervention ?',
      );
    }
    for (final (item, reason) in report.excluded) {
      if (item.replacement || reason.startsWith('Période')) continue;
      add(
        Category.request,
        '$reason · ${evidence(item)}',
        'Pouvez-vous confirmer la date, la lecture et l’unité avec une pièce lisible ?',
      );
    }
    inspect(data.inspections);
    if (!data.history.any((e) => e.confirmed)) {
      add(
        Category.request,
        data.history.isEmpty
            ? 'HistoVec · aucun relevé'
            : 'HistoVec · transcription à vérifier',
        'Pouvez-vous partager le rapport HistoVec pour vérifier l’historique ?',
      );
    }
    for (final item in data.history.where((e) => e.confirmed)) {
      add(
        Category.documented,
        'HistoVec · ${item.title}\n${item.dates}',
        'Le rapport peut être partiel. Vérifie les justificatifs disponibles.',
      );
      if (item.kind == HistoryKind.damage) {
        add(
          Category.request,
          'HistoVec · ${item.title}\n${item.dates}',
          'Quels justificatifs de réparation pouvez-vous présenter ?',
        );
      }
    }
    for (final item in data.events.where(
      (e) => e.service != null && e.confirmed,
    )) {
      add(
        Category.documented,
        '${item.title} · ${evidence(item)}',
        'Conserve la référence de la pièce pour la visite.',
      );
    }
    add(
      Category.request,
      'Version exacte non vérifiée dans ce dossier',
      'Pouvez-vous confirmer le code D.2.1 et la motorisation ?',
    );
  }

  void inspect(InspectionLog log) {
    final last = log.latestReports;
    final status = log.status;
    String describe(Inspection item) =>
        '${item.source.label} · ${item.dateLabel} · ${item.verdict.label} · Contre-visite · ${item.followUp.label}';
    final reason = last.isEmpty
        ? 'Contrôle technique · aucun PV daté'
        : last.map(describe).join('\n');
    switch (status) {
      case InspectionStatus.missing:
        add(
          Category.request,
          log.entries.isEmpty
              ? 'Contrôle technique · aucun PV consulté'
              : 'Contrôle déclaré sans PV consulté',
          'Pouvez-vous fournir le dernier PV lisible avec sa date, son résultat et le kilométrage ?',
        );
      case InspectionStatus.uncertain:
        add(
          Category.conflict,
          log.entries.map(describe).join('\n'),
          'Quel est le dernier contrôle ? Pouvez-vous préciser les dates et les résultats ?',
        );
      case InspectionStatus.incomplete:
        add(
          Category.request,
          reason,
          'Pouvez-vous fournir la date et le résultat lisible du dernier PV ?',
        );
      case InspectionStatus.pending:
      case InspectionStatus.negative:
        add(
          Category.request,
          reason,
          'Pouvez-vous fournir le PV après contre-visite et les justificatifs de réparation ?',
        );
      case InspectionStatus.satisfied:
        add(
          Category.documented,
          reason,
          log.requireFavorable
              ? status.label
              : 'Dernier résultat favorable relevé.',
        );
    }
  }
}
