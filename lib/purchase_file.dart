import 'package:flutter/foundation.dart';

import 'car.dart';
import 'history.dart';
import 'identifier_match.dart';
import 'inspection.dart';
import 'saving.dart';
import 'summary.dart';
import 'timeline.dart';

/// Points to a catalogue row. The row itself is never copied, so a saved file
/// cannot show altered catalogue values.
typedef CarReference = ({String edition, int row, String cnit});

/// Une déclaration ne modifie jamais les données d'homologation.
class PurchaseFile {
  PurchaseFile(this.alias);
  final String alias;
  final inspections = InspectionLog();
  Car? candidate;

  /// Saved record whose catalogue row is not loaded, or no longer exists.
  CarReference? unresolved;
  String model = '';
  final matches = <Identifier, MatchResult>{};
  String mileage = '';
  String declarationDate = '';
  bool fromSeller = false;
  final history = <HistoryFact>[];
  final services = <ServiceRecord>[];

  CarReference? get reference => switch (candidate) {
    final car? => (edition: car.edition.id, row: car.rowNumber, cnit: car.cnit),
    null => unresolved,
  };

  void associate(Car? car) {
    candidate = car;
    unresolved = null;
  }

  /// True as soon as a reload would lose an entry or a choice.
  /// A new field must also be added to saved_format.dart.
  bool get hasData =>
      reference != null ||
      model.isNotEmpty ||
      mileage.isNotEmpty ||
      declarationDate.isNotEmpty ||
      fromSeller ||
      matches.isNotEmpty ||
      history.isNotEmpty ||
      services.isNotEmpty ||
      inspections.entries.isNotEmpty ||
      inspections.requireFavorable;

  PurchaseSummary summary(DateTime today) => PurchaseSummary.prepare(
    today: today,
    matches: matches,
    candidate: candidate,
    history: history,
    inspections: inspections,
    services: services,
    announcedKm: ReadingInput.announcement.parse(mileage),
    declarationDate: declarationDate,
    fromSeller: fromSeller,
  );

  Timeline timeline() => Timeline(
    inspections: inspections,
    history: history,
    services: services,
    model: model,
    announcedKm: ReadingInput.announcement.parse(mileage),
    declarationDate: declarationDate,
    fromSeller: fromSeller,
  );
}

/// The two files of the page. Without a [FileStore], they stay in memory.
class PurchaseSession extends ChangeNotifier {
  PurchaseSession({FileStore? store}) {
    saving = Saving(this, store)..restore();
  }

  static const aliases = ['Voiture A', 'Voiture B'];
  static List<PurchaseFile> empty() => [
    for (final name in aliases) PurchaseFile(name),
  ];

  late final Saving saving;
  List<PurchaseFile> _files = empty();
  List<PurchaseFile> get files => List.unmodifiable(_files);
  int active = 0;
  PurchaseFile get current => _files[active];
  bool get hasData => _files.any((file) => file.hasData);

  /// Call after any change to a file: saves it and refreshes the open page.
  void changed() {
    saving.save();
    notifyListeners();
  }

  /// Displays other files, without writing them.
  void show(List<PurchaseFile> files) {
    _files = files;
    active = 0;
    notifyListeners();
  }

  /// Links the saved records to the catalogue rows that are now loaded.
  void resolve(Iterable<Car> cars) {
    final waiting = _files.where((file) => file.unresolved != null).toList();
    if (waiting.isEmpty) return;
    for (final car in cars) {
      for (final file in waiting) {
        if (car.rowNumber == file.unresolved?.row &&
            car.edition.id == file.unresolved?.edition &&
            car.cnit == file.unresolved?.cnit) {
          file.associate(car);
        }
      }
    }
    // Listeners may call this method again, so only tell them about a change.
    if (waiting.any((file) => file.candidate != null)) notifyListeners();
  }

  void clear({required bool all}) {
    for (final (index, file) in _files.indexed) {
      if (all || active == index) _files[index] = PurchaseFile(file.alias);
    }
    if (all) {
      active = 0;
      // The saved copy must go too, even one that this page did not write.
      saving.replace();
    }
    changed();
  }
}
