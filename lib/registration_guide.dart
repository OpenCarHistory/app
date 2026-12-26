import 'package:material_ui/material_ui.dart';

import 'car.dart';

/// Une seule question à la fois, sans choisir de ligne pour l’acheteur.
String versionQuestion(Car left, Car right) {
  bool distinct(String a, String b) => a.isNotEmpty && b.isNotEmpty && a != b;

  if (distinct(left.code, right.code)) {
    return 'Les CNIT diffèrent. Demande au vendeur le code complet de la case D.2.1 et compare-le aux deux fiches.';
  }
  final a = normalize(left.tvv).replaceAll(' ', '');
  final b = normalize(right.tvv).replaceAll(' ', '');
  if (distinct(a, b)) {
    return 'Demande au vendeur le type, la variante et la version. Relis les caractères qui diffèrent entre les deux fiches.';
  }
  final fuels = [
    for (final car in [left, right])
      car.energyCode.split('/').map((s) => s.trim()).toList()..sort(),
  ];
  final bothKnown = fuels.every((codes) => !codes.contains(''));
  final sameCodes = fuels.first.join('/') == fuels.last.join('/');
  final differentPower =
      left.kw != null && right.kw != null && left.kw != right.kw;
  if (bothKnown && sameCodes && left.energyCode != right.energyCode) {
    const caution =
        'Les mêmes codes d’énergie figurent dans un ordre différent.';
    return differentPower
        ? '$caution Demande à quelle énergie correspond chaque puissance en kW avant de choisir.'
        : '$caution Cet ordre ne suffit pas pour choisir une version.';
  }
  if (differentPower) {
    return 'Demande la puissance en kW et compare-la aux deux fiches. Attention aux hybrides, la valeur peut concerner un seul moteur.';
  }
  if (bothKnown && !sameCodes) {
    return 'Demande quelle énergie utilise le véhicule. Vérifie les codes inconnus avec le constructeur.';
  }
  if (distinct(left.tvv, right.tvv) && a == b) {
    return 'Une différence de présentation du type, de la variante ou de la version ne prouve pas une différence mécanique.';
  }
  return 'Les informations disponibles ne permettent pas de trancher. Garde les deux hypothèses et vérifie la version auprès du constructeur.';
}

class RegistrationGuideButton extends StatelessWidget {
  const RegistrationGuideButton({super.key});

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    icon: const Icon(Icons.help_outline),
    label: const Text('Carte grise ou plaque seule ?'),
    onPressed: () {
      FocusScope.of(context).unfocus();
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => const _RegistrationGuide(),
      );
    },
  );
}

class _RegistrationGuide extends StatelessWidget {
  const _RegistrationGuide();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget heading(String label) => Semantics(
      header: true,
      child: Text(label, style: theme.textTheme.titleLarge),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading('Tu as seulement la plaque ?'),
          const SizedBox(height: 8),
          const Text(
            'Ne la saisis pas. Aucune recherche par plaque. Commence avec la marque et le modèle de l’annonce.',
          ),
          const SizedBox(height: 16),
          heading('Lire la carte grise'),
          const SizedBox(height: 8),
          const Text(
            'Demande seulement le code D.2.1 au vendeur. Pas besoin de photo du certificat, de nom, d’adresse ou de VIN.',
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: DefaultTextStyle.merge(
              style: TextStyle(color: theme.colorScheme.onSecondaryContainer),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Exemple fictif',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Divider(),
                  Text('D.2.1 · CNIT'),
                  Text(
                    'TYPE-EXEMPLE',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Le CNIT est un code de type. Il peut correspondre à plusieurs lignes et ne permet pas d’identifier une voiture précise.',
          ),
          const SizedBox(height: 16),
          heading('Plusieurs résultats ?'),
          const SizedBox(height: 8),
          const Text(
            'Coche deux fiches puis ouvre le comparatif pour voir quoi vérifier. En cas de doute, garde la version à confirmer.',
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer le guide'),
          ),
        ],
      ),
    );
  }
}
