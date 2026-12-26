import 'car.dart';
import 'checklist.dart';
import 'history.dart';
import 'identifier_match.dart';
import 'inspection.dart';
import 'mileage.dart';
import 'observation_date.dart';
import 'timeline.dart';

typedef SummaryLine = ({String title, String detail});

class SummarySection {
  SummarySection(this.heading, Iterable<SummaryLine> lines)
    : lines = List.unmodifiable(lines);
  final String heading;
  final List<SummaryLine> lines;
}

/// Projection figée. Pas de dossier, de texte d’annonce ou de pièce dans la vue.
class PurchaseSummary {
  PurchaseSummary._(this.date, this.model, Iterable<SummarySection> sections)
    : sections = List.unmodifiable(sections);

  final String date;
  final String model;
  final List<SummarySection> sections;
  static const warning =
      'Version à confirmer. Un historique incomplet ne permet pas d’exclure un sinistre.';

  factory PurchaseSummary.prepare({
    required DateTime today,
    required Map<Identifier, MatchResult> matches,
    required InspectionLog inspections,
    required List<HistoryFact> history,
    required List<ServiceRecord> services,
    required bool fromSeller,
    int? announcedKm,
    String declarationDate = '',
    Car? candidate,
  }) {
    // Les dates d’entretien peuvent être partielles. Ne jamais recopier un
    // champ non conforme, y compris dans les justifications des questions.
    final data = Timeline(
      model: '',
      announcedKm: announcedKm,
      declarationDate: declarationDate,
      fromSeller: fromSeller,
      inspections: inspections,
      history: history,
      services: [
        for (final item in services)
          ServiceRecord(
            source: item.source,
            date: validateEventDate(item.date) == null ? item.date.trim() : '',
            confirmed: item.confirmed,
            consulted: item.consulted,
            reading: item.reading,
            unit: item.unit,
            replacement: item.replacement,
            operations: item.operations,
          ),
      ],
    );
    final report = MileageReport(data);
    final checks = Checklist(data, report, matches: matches);
    final dated = [
      for (final day in data.days.reversed) ...data.byDay[day]!,
      ...data.undated,
    ];
    final facts = dated.where((e) => e.confirmed);
    final declarations = dated.where((e) => !e.confirmed);
    final conflicts = checks.groups[Category.conflict]!;
    final questions = checks.groups[Category.request]!;
    SummaryLine describe(Observation e) => (
      title: '${e.when} · ${e.source}',
      detail: [
        if (e.announced && e.reading != null)
          '${number(e.reading!)} km annoncés · hors calcul'
        else ...[
          e.title,
          if (e.reading != null) '${number(e.reading!)} ${e.unit.label}',
        ],
        if (e.consulted != null) 'Consulté le ${formatDay(e.consulted!)}',
        if (!e.confirmed) 'À vérifier',
      ].join(' · '),
    );
    String count(int value, String unit) =>
        '$value $unit${value > 1 ? "s" : ""}';
    final status = inspections.status;
    final inspectionLabel = switch (status) {
      InspectionStatus.satisfied when !inspections.requireFavorable =>
        'Dernier PV favorable.',
      InspectionStatus.negative when !inspections.requireFavorable =>
        'Dernier PV défavorable.',
      _ => status.label,
    };
    final overview = SummarySection('Avant la visite', [
      (
        title:
            '${count(conflicts.length, 'écart')} à clarifier · ${count(questions.length, 'demande')}',
        detail:
            'Relevés documentés · ${facts.length}. Transcriptions manuelles, authenticité non vérifiée.',
      ),
      (
        title: 'Contrôle technique · $inspectionLabel',
        detail: 'Selon les relevés du dossier. La validité réglementaire reste à vérifier.',
      ),
      if (history.any((item) => item.kind == HistoryKind.situation))
        (
          title: 'HistoVec · Situation administrative',
          detail: HistoryFact.situationWarning,
        ),
      if (candidate != null)
        (
          title: 'Fiche candidate · ${candidate.edition.label}',
          detail: [
            if (candidate.fuel.isNotEmpty) candidate.fuel,
            if (candidate.kw != null) '${numberOrDecimal(candidate.kw!)} kW',
            if (candidate.gearbox.isNotEmpty) 'Boîte ${candidate.gearbox}',
            'Type homologué, date de fabrication inconnue',
            candidate.edition.license ?? 'Licence à vérifier',
          ].join(' · '),
        ),
    ]);
    return PurchaseSummary._(
      formatDay(today),
      candidate == null
          ? 'Aucune fiche associée'
          : '${candidate.make} ${candidate.name}',
      [
        overview,
        for (final category in [Category.conflict, Category.request])
          if (checks.groups[category]!.isNotEmpty)
            SummarySection(category.label, [
              for (final check in checks.groups[category]!)
                (title: check.reason, detail: check.action),
            ]),
        SummarySection('Faits documentés', [
          if (facts.isEmpty)
            (
              title: 'Aucun justificatif confirmé',
              detail: 'Demander les pièces au vendeur.',
            ),
          ...facts.map(describe),
        ]),
        SummarySection('Déclarations et mentions à vérifier', [
          ...declarations.map(describe),
          if (declarations.isEmpty)
            (
              title: 'Aucune valeur à présenter',
              detail: 'Les textes libres sont exclus.',
            ),
        ]),
        SummarySection('Calculs du compteur', [
          if (report.changes.isEmpty)
            (
              title: 'Aucun écart calculable',
              detail: 'Vérifier dates, unités et justificatifs.',
            ),
          for (final change in report.changes.reversed)
            (
              title: change.label,
              detail: '${evidence(change.before)}\n${evidence(change.after)}',
            ),
        ]),
      ],
    );
  }
}

String numberOrDecimal(double value) => value == value.truncateToDouble()
    ? value.toStringAsFixed(0)
    : value.toString().replaceFirst('.', ',');
