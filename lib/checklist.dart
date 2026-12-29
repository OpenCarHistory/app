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
    if (report.announcedBelow case final gap?) {
      add(
        Category.conflict,
        'Kilométrage annoncé inférieur à un relevé antérieur\n${evidence(gap.before)}\n${evidence(gap.after)}',
        'Pouvez-vous vérifier ces deux valeurs et fournir un justificatif si le compteur a été remplacé ?',
      );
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
        '${item.title} · ${evidence(item)}',
        'Quels étaient la date et les relevés avant et après l’intervention ?',
      );
    }
    for (final (item, reason) in report.excluded) {
      if (item.replacement || reason.startsWith('Période')) continue;
      // Demander en une fois la preuve des travaux et du relevé associé.
      if (!item.confirmed && item.service?.operations.isNotEmpty == true)
        continue;
      add(
        Category.request,
        '$reason · ${evidence(item)}',
        item.announced && item.day != null
            ? 'Pouvez-vous fournir un justificatif du kilométrage annoncé avec la date de lecture du compteur ?'
            : 'Pouvez-vous confirmer la date, la lecture et l’unité avec une pièce lisible ?',
      );
    }
    inspect(data.inspections);
    // Une confirmation ne vaut que pour la transcription relue.
    final confirmed = data.history.where((item) => item.confirmed).toList();
    for (final item in data.history.where((item) => !item.confirmed)) {
      add(
        Category.request,
        'Transcription à vérifier · ${_historyEvidence(item)}',
        'Relis cette mention dans le rapport et vérifie sa date si elle est indiquée.',
      );
    }
    _checkDatedMentions(confirmed, HistoryKind.situation);
    _checkDatedMentions(confirmed, HistoryKind.owners);
    if (confirmed.isEmpty) {
      add(
        Category.request,
        data.history.isEmpty
            ? 'HistoVec · aucun relevé'
            : 'HistoVec · aucune transcription confirmée',
        'Pouvez-vous partager le rapport HistoVec pour vérifier l’historique ?',
      );
    }
    for (final item in confirmed) {
      add(
        Category.documented,
        _historyEvidence(item),
        item.kind == HistoryKind.situation ? HistoryFact.situationWarning : 'Le rapport peut être partiel. Vérifie les justificatifs disponibles.',
      );
      if (item.kind == HistoryKind.damage) {
        add(
          Category.request,
          _historyEvidence(item),
          'Quels justificatifs de réparation pouvez-vous présenter ?',
        );
      }
    }
    for (final item in data.events) {
      final service = item.service;
      if (service == null) continue;
      final reason = '${item.title} · ${evidence(item)}';
      if (item.confirmed) {
        add(
          Category.documented,
          reason,
          'Conserve la référence de la pièce pour la visite.',
        );
      } else if (service.operations.isNotEmpty && !item.replacement) {
        add(
          Category.request,
          reason,
          item.reading == null
              ? 'Pouvez-vous présenter le justificatif de ces travaux pour vérifier les opérations et leur date ?'
              : 'Pouvez-vous présenter le justificatif de ces travaux pour vérifier les opérations, la date, la lecture et l’unité du compteur ?',
        );
      }
    }
    add(
      Category.request,
      'Version exacte non vérifiée dans ce dossier',
      'Pouvez-vous confirmer le code D.2.1 et la motorisation ?',
    );
  }

  String _historyEvidence(HistoryFact fact) =>
      'HistoVec · ${fact.title}\n${fact.dates}';

  // La consultation peut être postérieure au constat. Seul le jour du
  // constat permet de rapprocher des mentions, sans présumer leur ordre.
  void _checkDatedMentions(List<HistoryFact> confirmed, HistoryKind kind) {
    final owners = kind == HistoryKind.owners;
    final byDay = <DateTime, List<HistoryFact>>{};
    for (final fact in confirmed.where((e) => e.kind == kind)) {
      final day = fact.day;
      final reason = _historyEvidence(fact);
      final missing = owners
          ? fact.owners == null
          : fact.situation == AdministrativeNote.unknown;
      if (day == null || missing) {
        add(
          Category.request,
          reason,
          owners
              ? 'Pouvez-vous préciser le nombre de propriétaires indiqué et la date du constat sur le rapport HistoVec ?'
              : 'Pouvez-vous préciser la mention et la date du constat sur le rapport HistoVec ?',
        );
      } else {
        (byDay[day] ??= []).add(fact);
      }
    }
    final days = byDay.keys.toList()..sort();
    for (final day in days.reversed) {
      final facts = byDay[day]!;
      final evidence = facts.map(_historyEvidence).toSet().join('\n');
      if (owners) {
        if (facts.map((e) => e.owners).toSet().length > 1) {
          add(
            Category.conflict,
            'Nombre de propriétaires différent le même jour\n$evidence',
            'Pouvez-vous vérifier le nombre indiqué et la date du constat sur chaque rapport ?',
          );
        }
        continue;
      }
      final notes = facts.map((e) => e.situation).toSet();
      if (notes.length > 1) {
        add(
          Category.conflict,
          'Mentions différentes le même jour\n$evidence',
          'Pouvez-vous vérifier les mentions sur chaque rapport et fournir un constat à jour ?',
        );
      } else if (day == days.last && notes.single != AdministrativeNote.clear) {
        add(
          Category.request,
          evidence,
          'Pouvez-vous partager la situation actualisée et les justificatifs disponibles ?',
        );
      }
    }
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
          'Quel est le dernier contrôle ? Pouvez-vous préciser les dates, les résultats et les éventuelles contre-visites ?',
        );
      case InspectionStatus.incomplete:
        add(
          Category.request,
          reason,
          'Pouvez-vous fournir la date et le résultat lisible du dernier PV ?',
        );
      case InspectionStatus.negative:
        add(
          Category.request,
          reason,
          'Quelles suites ont été données à ce contrôle ? Pouvez-vous fournir les justificatifs et tout PV plus récent ?',
        );
      case InspectionStatus.pending:
        final declarations = log.entries.where(
          (item) =>
              item.source == InspectionSource.declaration &&
              item.day == last.first.day &&
              item.followUp == FollowUp.required,
        );
        add(
          Category.request,
          [reason, ...declarations.map(describe)].join('\n'),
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
