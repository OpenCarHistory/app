import 'observation_date.dart';

enum HistoryKind {
  consultation('Consultation du rapport'),
  transfer('Changement de titulaire'),
  damage('Sinistre à réparation contrôlée'),
  situation('Situation administrative'),
  owners('Nombre de propriétaires indiqué');

  String get dateLabel => switch (this) {
    HistoryKind.transfer || HistoryKind.damage => 'Date de l’événement',
    HistoryKind.situation || HistoryKind.owners => 'Date du constat',
    HistoryKind.consultation => 'Date du rapport',
  };

  const HistoryKind(this.label);
  final String label;
}

enum AdministrativeNote {
  unknown('Non renseignée'),
  pledge('Gage mentionné'),
  opposition('Opposition mentionnée'),
  both('Gage et opposition mentionnés'),
  clear('Aucun gage ni opposition signalé');

  const AdministrativeNote(this.label);
  final String label;
}

/// Transcription manuelle. Aucune adresse de partage ni identité.
class HistoryFact {
  static const situationWarning =
      'Les mentions du rapport ne garantissent pas la situation administrative actuelle.';

  const HistoryFact({
    required this.kind,
    required this.confirmed,
    this.day,
    this.consulted,
    this.owners,
    this.situation = AdministrativeNote.unknown,
  });

  final HistoryKind kind;
  final DateTime? day;
  final DateTime? consulted;
  final bool confirmed;
  final int? owners;
  final AdministrativeNote situation;

  String get title => switch (kind) {
    HistoryKind.owners =>
      'Nombre de propriétaires indiqué · ${owners ?? "inconnu"}',
    HistoryKind.situation => 'Situation administrative · ${situation.label}',
    _ => kind.label,
  };

  String get provenance =>
      'HistoVec · ${confirmed ? "Transcription confirmée" : "À vérifier"}';
  String get dates =>
      '${kind.dateLabel} · ${day == null ? "inconnue" : formatDay(day!)}\n'
      'Consultation · ${consulted == null ? "date inconnue" : formatDay(consulted!)}';
}
