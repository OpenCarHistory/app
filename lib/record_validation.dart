import 'package:flutter/widgets.dart';

/// Après un enregistrement refusé, le champ et son message peuvent se
/// trouver au-dessus du bouton, surtout avec un texte agrandi.
bool validateRecord(FormState form) {
  final errors = form.validateGranularly();
  if (errors.isEmpty) return true;

  final field = errors.first;
  // Attendre que la mise en page tienne compte des lignes du message.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (field.mounted && field.hasError) {
      Scrollable.ensureVisible(field.context, alignment: 0.5);
    }
  });
  return false;
}
