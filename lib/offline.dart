import 'package:material_ui/material_ui.dart';

import 'car.dart';
import 'offline_stub.dart' if (dart.library.js_interop) 'offline_web.dart';

class OfflinePage extends StatefulWidget {
  const OfflinePage({super.key, this.run = offlineAction});

  // L’interface du cache n’accepte que des commandes, jamais de dossier.
  final Future<String> Function(String action) run;

  @override
  State<OfflinePage> createState() => _OfflinePageState();
}

class _OfflinePageState extends State<OfflinePage> with WidgetsBindingObserver {
  String status = '';
  bool pending = false;
  String? notice;
  String? missing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !pending) refresh();
  }

  Future<void> refresh([String action = 'status']) async {
    if (pending) return;
    setState(() {
      pending = true;
      notice = null;
    });
    String result;
    String? message;
    try {
      result = await widget.run(action);
      if (action == 'purge' && result == 'absent') {
        message = 'Copie publique supprimée. Le dossier en cours reste ouvert.';
      }
    } catch (_) {
      message = switch (action) {
        'prepare' => 'Préparation interrompue. Vérifie la connexion et l’espace disponible.',
        'purge' =>
          'Suppression incomplète. Vérifie les données de site du navigateur.',
        _ => null,
      };
      result = 'unsupported';
      if (action != 'status') {
        try {
          result = await widget.run('status');
        } catch (_) {
          // Le stockage peut être désactivé par le navigateur.
        }
      }
    }
    if (mounted) {
      setState(() {
        final parts = result.split(':');
        status = parts.first;
        missing = parts.length == 2 ? parts.last : null;
        pending = false;
        notice = message;
      });
    }
  }

  Future<void> purge() async {
    final consent = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Supprimer la copie publique ?'),
        content: const Text(
          'La prochaine ouverture nécessitera une connexion. Les dossiers en mémoire et les PDF déjà enregistrés restent inchangés.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (mounted && consent == true) await refresh('purge');
  }

  String get description => switch (status) {
    'ready' => 'Prêt hors ligne. L’application et le catalogue public sont disponibles sur cet appareil.',
    'waiting' => 'Mise à jour prête. Termine ta saisie puis ferme tous les onglets de l’application pour utiliser la nouvelle version.',
    'busy' => 'Préparation en cours. Vérifie à nouveau dans un instant.',
    'incomplete' => [
      'Copie incomplète.',
      if (missing != null) 'Éléments manquants · $missing.',
      'Reviens en ligne pour la réparer avant de partir.',
    ].join(' '),
    'absent' => 'Pas de copie hors ligne. La prochaine ouverture nécessite une connexion.',
    _ => 'Mode hors ligne indisponible. Utilise un navigateur récent, une connexion sécurisée et autorise le stockage du site.',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canPrepare = ['ready', 'incomplete', 'absent'].contains(status);
    return Scaffold(
      appBar: AppBar(title: const Text('Hors ligne')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Catalogue ${march2015.label}',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      pending
                          ? 'Vérification des ressources en cours…'
                          : [
                              if (notice != null) notice!,
                              description,
                            ].join('\n\n'),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  if (pending) const LinearProgressIndicator(),
                  const SizedBox(height: 16),
                  const Text(
                    'Prépare la copie en ligne avant ta visite. Prévois environ 20 Mo pour la recherche, les fiches et les outils du dossier. Les sites externes restent accessibles uniquement avec une connexion.',
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Aucune saisie enregistrée. Recharger ou fermer la page efface tes dossiers. Le navigateur peut supprimer la copie publique pour libérer de l’espace.',
                  ),
                  const SizedBox(height: 16),
                  if (canPrepare)
                    FilledButton(
                      onPressed: pending ? null : () => refresh('prepare'),
                      child: Text(switch (status) {
                        'ready' => 'Rechercher une mise à jour',
                        'incomplete' => 'Réparer la copie',
                        _ => 'Préparer hors ligne',
                      }),
                    ),
                  OutlinedButton(
                    onPressed: pending ? null : () => refresh(),
                    child: const Text('Vérifier la disponibilité'),
                  ),
                  if (['ready', 'waiting', 'incomplete'].contains(status))
                    TextButton(
                      onPressed: pending ? null : purge,
                      child: const Text('Supprimer la copie publique'),
                    ),
                  const Divider(height: 32),
                  Text(
                    'Sur l’écran d’accueil',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Sur iPhone, ouvre le menu de partage de Safari puis « Sur l’écran d’accueil ». Sur Android, ouvre le menu de Chrome puis « Ajouter à l’écran d’accueil ».',
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'L’installation est facultative. Lance l’icône en ligne et vérifie la copie depuis cette fenêtre. Le stockage peut être distinct de celui du navigateur.',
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
