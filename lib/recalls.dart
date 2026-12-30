import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'car.dart';
import 'observation_date.dart';
import 'public_link.dart';
import 'recall_edition.dart';

class RecallButton extends StatelessWidget {
  const RecallButton({super.key, this.cars = const []});
  final List<Car> cars;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    icon: const Icon(Icons.campaign_outlined),
    label: const Text('Vérifier les rappels'),
    onPressed: () => Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => RecallGuide(cars: cars)),
    ),
  );
}

class RecallGuide extends StatelessWidget {
  const RecallGuide({super.key, this.cars = const [], this.today});
  final List<Car> cars;

  /// Current day by default.
  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    final title = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(title: const Text('Rappels')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('À confirmer avec le constructeur', style: title),
                  const SizedBox(height: 8),
                  const Text(
                    'Même si tu ne trouves aucun avis, un rappel peut concerner le véhicule.',
                  ),
                  const SizedBox(height: 12),
                  _EditionStatus(today),
                  if (cars.isNotEmpty) ...[
                    const Divider(height: 32),
                    Text('Repères du catalogue', style: title),
                    for (final car in cars)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          [
                            '${car.make} ${car.name}',
                            if (car.tvv.isNotEmpty) 'Variante ${car.tvv}',
                            car.edition.label,
                          ].join(' · '),
                        ),
                      ),
                  ],
                  const SizedBox(height: 12),
                  const Text(
                    'Deux versions peuvent porter le même nom. Demande la date de fabrication. La date du catalogue, la mise en vente et la première immatriculation ne la remplacent pas.',
                  ),
                  const Divider(height: 32),
                  Text('Que demander avant l’achat ?', style: title),
                  const SizedBox(height: 8),
                  const Text(
                    'Contacte le constructeur ou un réparateur agréé. Demande quelles campagnes concernent ce véhicule précis, lesquelles restent à faire et quelles consignes de sécurité suivre avant de rouler.',
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Si le vendeur annonce une réparation, demande un justificatif daté avec la référence de la campagne. Un avis public ne prouve pas que les travaux ont été réalisés.',
                  ),
                  const Divider(height: 32),
                  Text('Consulter les avis publics', style: title),
                  const SizedBox(height: 8),
                  const Text(
                    'Recherche la marque et le modèle sur RappelConso (France) ou Safety Gate (Union européenne). Vérifie le pays, la période de fabrication et les consignes de l’avis à jour.',
                  ),
                  const SizedBox(height: 12),
                  const Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      PublicLink(PublicPage.rappelConso),
                      PublicLink(PublicPage.safetyGate),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Says which copy of the notices the app holds and how old it is.
class _EditionStatus extends StatefulWidget {
  const _EditionStatus(this.today);
  final DateTime? today;

  @override
  State<_EditionStatus> createState() => _EditionStatusState();
}

class _EditionStatusState extends State<_EditionStatus> {
  // Read here only, so that the notices do not slow down the first screen.
  final Future<RecallEdition> edition = rootBundle
      .loadString(recallAsset)
      .then(RecallEdition.decode);

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: edition,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Text(
          'La copie des avis RappelConso est indisponible. Consulte directement le site.',
        );
      }
      final edition = snapshot.data;
      if (edition == null) return const Text('Lecture des avis…');
      final date = formatDay(edition.retrieved);
      final count = edition.notices.length;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'L’application contient $count avis RappelConso pour les voitures et les deux-roues, copie du $date. Elle ne les compare pas à ton véhicule. Source DGCCRF, sous Licence Ouverte 2.0.',
          ),
          if (edition.isOutdated(widget.today ?? DateTime.now())) ...[
            const SizedBox(height: 12),
            const Text(
              'Cette copie a plus de 30 jours ou sa date est incertaine. Des avis ont pu être ajoutés, corrigés ou retirés. Consulte le site pour l’état actuel.',
            ),
          ],
        ],
      );
    },
  );
}
