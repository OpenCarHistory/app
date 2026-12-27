import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'histovec_stub.dart' if (dart.library.js_interop) 'histovec_web.dart';

const buyerGuide = 'https://histovec.interieur.gouv.fr/histovec/acheteur';
const defaultMessage =
    'Bonjour, avant de me déplacer, pourriez-vous me partager le rapport HistoVec, '
    'le dernier procès-verbal de contrôle technique avec le résultat et le kilométrage '
    'lisibles, ainsi que les justificatifs d’entretien récents ? '
    'Vous pouvez masquer vos coordonnées et les informations personnelles inutiles. Merci !';

class SellerRequestButton extends StatelessWidget {
  const SellerRequestButton({super.key});

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: () => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SellerRequest())),
    icon: const Icon(Icons.description_outlined),
    label: const Text('Demander les documents'),
  );
}

class SellerRequest extends StatefulWidget {
  const SellerRequest({super.key});

  @override
  State<SellerRequest> createState() => _SellerRequestState();
}

class _SellerRequestState extends State<SellerRequest> {
  final message = TextEditingController(text: defaultMessage);
  bool copying = false;
  String? feedback;
  bool showAddress = false;

  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }

  Future<void> copy() async {
    final text = message.text;
    if (copying || text.trim().isEmpty) return;
    setState(() {
      copying = true;
      feedback = null;
    });
    String result;
    try {
      await Clipboard.setData(ClipboardData(text: text));
      result = 'Message copié. Aucun envoi effectué.';
    } catch (_) {
      if (!mounted) return;
      message.selection = TextSelection(
        baseOffset: 0,
        extentOffset: message.text.length,
      );
      result = 'Copie indisponible. Sélectionne le texte et utilise « Copier » sur ton appareil.';
    }
    if (!mounted) return;
    setState(() {
      copying = false;
      if (message.text == text) feedback = result;
    });
  }

  void guide() {
    try {
      openGuide(buyerGuide);
    } catch (_) {
      // Certains navigateurs refusent l’ouverture d’un nouvel onglet.
    }
    setState(() => showAddress = true);
  }

  @override
  Widget build(BuildContext context) {
    final title = Theme.of(context).textTheme.titleLarge;
    return Scaffold(
      appBar: AppBar(title: const Text('Justificatifs')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('À demander au vendeur', style: title),
                  const SizedBox(height: 12),
                  const Text(
                    '• Rapport HistoVec partagé par le vendeur\n'
                    '• Dernier PV de contrôle technique et éventuelle contre-visite\n'
                    '• Carnet ou factures d’entretien utiles',
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Ce brouillon disparaît en quittant la page. Évite les identifiants et les liens privés. '
                    'Une copie reste dans le presse-papiers de ton appareil.',
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    autofillHints: null,
                    enableIMEPersonalizedLearning: false,
                    controller: message,
                    minLines: 5,
                    maxLines: null,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: const InputDecoration(
                      labelText: 'Message à personnaliser',
                      alignLabelWithHint: true,
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(() => feedback = null),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: copying || message.text.trim().isEmpty
                        ? null
                        : copy,
                    icon: const Icon(Icons.copy_outlined),
                    label: const Text('Copier le message'),
                  ),
                  if (feedback != null)
                    Semantics(liveRegion: true, child: Text(feedback!)),
                  const Divider(height: 36),
                  Text('Si le vendeur ne partage pas HistoVec', style: title),
                  const SizedBox(height: 10),
                  const Text(
                    'Seul le titulaire de la carte grise peut créer le rapport. Certains véhicules '
                    'n’y figurent pas, par exemple avec une immatriculation provisoire. Une absence '
                    'de rapport ne prouve rien. Demande la raison et continue avec les autres pièces. '
                    'L’historique reste à vérifier.',
                  ),
                  const SizedBox(height: 20),
                  Text('Accidents et HistoVec', style: title),
                  const SizedBox(height: 10),
                  const Text(
                    'Même partagé, le rapport peut être incomplet. Il signale les sinistres suivis '
                    'd’une procédure de réparation contrôlée, sans détailler les travaux. S’il en '
                    'mentionne un, demande le rapport d’expertise et les factures. Les autres accidents '
                    'peuvent ne pas apparaître. Une absence de mention ne prouve pas l’absence d’accident.',
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Site officiel externe · ouverture dans un nouvel onglet',
                  ),
                  TextButton.icon(
                    onPressed: guide,
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Guide acheteur HistoVec'),
                  ),
                  if (showAddress) ...[
                    const Text(
                      'Si le guide ne s’ouvre pas, copie cette adresse publique.',
                    ),
                    const SelectableText(buyerGuide),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
