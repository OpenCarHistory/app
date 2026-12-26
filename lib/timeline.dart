import 'history.dart';
import 'inspection.dart';
import 'observation_date.dart';

enum ServiceSource {
  invoice('Facture'),
  book('Carnet d’entretien'),
  seller('Vendeur');

  const ServiceSource(this.label);
  final String label;
}

String? validateEventDate(String? input) {
  final date = input?.trim() ?? '';
  if (date.isEmpty) return null;
  // Les bornes servent à valider la période, jamais à dater un événement.
  if (RegExp(r'^\d{4}$').hasMatch(date)) return validatePastDay('01/01/$date');
  if (RegExp(r'^\d{2}/\d{4}$').hasMatch(date))
    return validatePastDay('01/$date');
  return validatePastDay(date);
}

/// Choix fermés pour ne pas recueillir de texte provenant d’une facture.
enum ServiceOperation {
  maintenance('Révision'),
  oil('Vidange'),
  filters('Filtres'),
  timing('Distribution'),
  brakes('Freins'),
  tires('Pneus'),
  clutch('Embrayage'),
  battery('Batterie');

  const ServiceOperation(this.label);
  final String label;

  // L’ordre des coches ne doit pas modifier le titre ni le regroupement.
  static String describe(Set<ServiceOperation> selected) =>
      values.where(selected.contains).map((item) => item.label).join(', ');
}

class ServiceRecord {
  ServiceRecord({
    required this.source,
    required this.date,
    required this.confirmed,
    this.consulted,
    this.reading,
    this.unit = ReadingUnit.unknown,
    this.replacement = false,
    Set<ServiceOperation> operations = const {},
  }) : operations = Set.unmodifiable(operations);

  final ServiceSource source;
  final String date;
  final DateTime? consulted;
  final int? reading;
  final ReadingUnit unit;
  final bool confirmed;
  final bool replacement;
  final Set<ServiceOperation> operations;

  String get title {
    final kind = replacement ? 'Remplacement du compteur' : 'Entretien';
    return operations.isEmpty
        ? kind
        : '$kind · ${ServiceOperation.describe(operations)}';
  }
}

/// Projection des pièces du dossier. Les sources restent modifiables séparément.
class Observation {
  Observation({
    required this.source,
    required this.title,
    required this.date,
    required this.confirmed,
    this.consulted,
    this.reading,
    this.unit = ReadingUnit.unknown,
    this.service,
    this.announced = false,
  });

  final String source;
  final String title;
  final String date;
  final DateTime? consulted;
  final bool confirmed;
  final int? reading;
  final ReadingUnit unit;
  final ServiceRecord? service;
  final bool announced;

  DateTime? get day => parseDay(date);
  bool get replacement => service?.replacement ?? false;
  String get when => date.isEmpty ? 'Date inconnue' : date;
  String get origin =>
      '$source · ${confirmed ? "Document consulté" : "À vérifier"}';
  String get label =>
      reading == null ? title : '$title · $reading ${unit.label}';
  // Deux faits même jour ne suffisent pas à identifier un doublon.
  Record? get duplicateKey => day == null
      ? null
      : (date, source, title, confirmed, consulted, reading, unit, announced);
}

class Timeline {
  Timeline({
    required this.inspections,
    required this.history,
    required this.services,
    required String model,
    required int? announcedKm,
    String declarationDate = '',
    required bool fromSeller,
  }) {
    if (model.trim().isNotEmpty || announcedKm != null) {
      events.add(
        Observation(
          title: model.trim().isEmpty ? 'Version à confirmer' : model.trim(),
          source: fromSeller ? 'Vendeur' : 'Annonce',
          // Le champ reste modifiable dans le dossier. Seule une date
          // valide peut rejoindre les questions et le rapport imprimable.
          date: validateEventDate(declarationDate) == null
              ? declarationDate.trim()
              : '',
          confirmed: false,
          reading: announcedKm,
          unit: ReadingUnit.km,
          announced: true,
        ),
      );
    }
    for (final ct in inspections.entries) {
      events.add(
        Observation(
          title:
              'CT · ${ct.verdict.label} · Contre-visite · ${ct.followUp.label}',
          source: ct.source.label,
          date: ct.day == null ? '' : formatDay(ct.day!),
          confirmed: ct.source == InspectionSource.report,
          reading: ct.reading,
          unit: ct.unit,
        ),
      );
    }
    for (final fact in history) {
      events.add(
        Observation(
          source: 'HistoVec',
          title: fact.title,
          date: fact.day == null ? '' : formatDay(fact.day!),
          confirmed: fact.confirmed,
          consulted: fact.consulted,
        ),
      );
    }
    for (final item in services) {
      events.add(
        Observation(
          source: item.source.label,
          title: item.title,
          date: item.date,
          consulted: item.consulted,
          confirmed: item.confirmed && item.source != ServiceSource.seller,
          reading: item.reading,
          unit: item.unit,
          service: item,
        ),
      );
    }
    // Même jour = même groupe, sans ordre horaire implicite.
    for (final event in events) {
      final day = event.day;
      if (day == null) {
        undated.add(event);
      } else {
        (byDay[day] ??= []).add(event);
      }
    }
  }

  final InspectionLog inspections;
  final List<HistoryFact> history;
  final List<ServiceRecord> services;
  final events = <Observation>[];
  final byDay = <DateTime, List<Observation>>{};
  final undated = <Observation>[];
  List<DateTime> get days => byDay.keys.toList()..sort();
}
