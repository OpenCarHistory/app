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
    builder: (context) => ConfirmationDialog(
      title: title,
      content: Text(message),
      action: action,
      onConfirm: () => Navigator.pop(context, true),
    ),
  );
  return accepted == true;
}

/// Quand la place manque, les actions défilent avec le contenu.
/// Le bouton de confirmation garde son action directe pour les liens externes.
class ConfirmationDialog extends StatelessWidget {
  const ConfirmationDialog({
    super.key,
    required this.title,
    required this.content,
    required this.action,
    required this.onConfirm,
  });
  final String title;
  final Widget content;
  final String action;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final height =
        size.height -
        MediaQuery.viewInsetsOf(context).vertical -
        MediaQuery.paddingOf(context).vertical;
    // Sur un écran assez haut, garder les boutons visibles même pendant
    // la lecture d’une adresse longue. Sinon, laisser défiler toute la boîte.
    final fixedActions =
        height >= 480 &&
        size.width >= 320 &&
        MediaQuery.textScalerOf(context).scale(16) <= 24;
    final buttons = [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(onPressed: onConfirm, child: Text(action)),
    ];
    return AlertDialog(
      insetPadding: const EdgeInsets.all(16),
      scrollable: true,
      title: Text(title),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          content,
          if (!fixedActions) ...[
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: buttons,
            ),
          ],
        ],
      ),
      actions: fixedActions ? buttons : null,
    );
  }
}
