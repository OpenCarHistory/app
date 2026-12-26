import 'package:material_ui/material_ui.dart';

/// Seule l’action explicite valide la modification. Retour, Échap et un appui
/// hors de la boîte conservent les données.
Future<bool> confirmChange(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final accepted = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      insetPadding: const EdgeInsets.all(16),
      scrollable: true,
      title: Text(title),
      // Faire défiler aussi les actions si le clavier ou le texte agrandi
      // ne laissent pas assez de hauteur pour deux boutons superposés.
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(message),
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(action),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  return accepted == true;
}
