import 'package:material_ui/material_ui.dart';

import 'car.dart';
import 'public_link.dart';

class RecallButton extends StatelessWidget {
  const RecallButton({super.key, this.cars = const []});
  final List<Car> cars;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    icon: const Icon(Icons.campaign_outlined),
    label: const Text('Vérifier les rappels'),
    onPressed: () => Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => _RecallGuide(cars)),
    ),
  );
}

class _RecallGuide extends StatelessWidget {
  const _RecallGuide(this.cars);
  final List<Car> cars;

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
                    'Aucune campagne n’est chargée dans l’application. Même si tu ne trouves aucun avis, un rappel peut concerner le véhicule.',
                  ),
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
