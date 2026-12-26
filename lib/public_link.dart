import 'package:material_ui/material_ui.dart';

import 'public_link_stub.dart'
    if (dart.library.js_interop) 'public_link_web.dart';

import 'public_page.dart';
export 'public_page.dart';

class PublicLink extends StatelessWidget {
  const PublicLink(this.page, {super.key, this.open = openPublicPage});
  final PublicPage page;
  final ValueChanged<String> open;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    icon: const Icon(Icons.open_in_new),
    label: Text(page.label),
    onPressed: () => showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Ouvrir un site externe ?'),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Le site s’ouvrira dans un nouvel onglet. Aucune donnée du dossier ne sera ajoutée au lien. Tu peux aussi copier cette adresse.',
            ),
            const SizedBox(height: 12),
            SelectableText(page.url),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              try {
                open(page.url);
                Navigator.pop(context);
              } catch (_) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Ouverture indisponible. Copie l’adresse du site.',
                    ),
                  ),
                );
              }
            },
            child: const Text('Ouvrir le site'),
          ),
        ],
      ),
    ),
  );
}
