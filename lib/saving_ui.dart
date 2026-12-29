import 'package:material_ui/material_ui.dart';

import 'confirmation.dart';
import 'files_stub.dart' if (dart.library.js_interop) 'files_web.dart';
import 'purchase_file.dart';
import 'saved_format.dart';
import 'saving.dart';

/// Tells whether the files are saved, and lets the user decide.
class SavingSection extends StatelessWidget {
  const SavingSection(this.session, {super.key});
  final PurchaseSession session;

  Future<void> resume(BuildContext context) async {
    final accepted =
        !session.hasData ||
        await confirmChange(
          context,
          title: 'Reprendre les dossiers enregistrés ?',
          message: 'Ils remplaceront les deux dossiers affichés ici.',
          action: 'Reprendre',
        );
    if (accepted) session.saving.restore();
  }

  Future<void> keep(BuildContext context) async {
    final accepted = await confirmChange(
      context,
      title: 'Garder les dossiers affichés ?',
      message: 'Ils remplaceront définitivement les dossiers enregistrés dans ce navigateur.',
      action: 'Remplacer',
    );
    if (!accepted) return;
    session.saving.replace();
    session.changed();
  }

  @override
  Widget build(BuildContext context) {
    final saving = session.saving;
    final state = saving.state;
    if (state == SavingState.on || state == SavingState.off) {
      final on = state == SavingState.on;
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Garder mes dossiers sur cet appareil'),
        subtitle: Text(
          on
              ? 'Dans ce navigateur, sans envoi. Toute personne qui utilise cet appareil peut les ouvrir.'
              : 'Rien n’est enregistré. Recharger la page efface les deux dossiers.',
        ),
        value: on,
        onChanged: (value) {
          value ? saving.turnOn() : saving.turnOff();
          session.changed();
        },
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(switch (state) {
            SavingState.conflict => 'Tes dossiers ont changé dans un autre onglet. Les changements faits ici ne sont plus enregistrés.',
            SavingState.unreadable => 'Les dossiers enregistrés sont abîmés ou viennent d’une version plus récente. Ils restent intacts, mais les changements faits ici ne sont pas enregistrés.',
            _ => 'Tes dossiers ne sont pas enregistrés dans ce navigateur. Recharger la page efface les deux dossiers.',
          }),
        ),
        if (state != SavingState.unavailable) ...[
          const SizedBox(height: 8),
          if (state == SavingState.conflict)
            OutlinedButton(
              onPressed: () => resume(context),
              child: const Text('Reprendre les dossiers enregistrés'),
            ),
          OutlinedButton(
            onPressed: () => keep(context),
            child: const Text('Garder les dossiers affichés'),
          ),
        ],
      ],
    );
  }
}

/// A file kept by the user survives a browser that clears its data.
class CopySection extends StatefulWidget {
  const CopySection(
    this.session, {
    super.key,
    this.save = saveCopy,
    this.open = openCopy,
  });
  final PurchaseSession session;
  final Future<bool> Function(String text) save;
  final Future<String?> Function() open;

  @override
  State<CopySection> createState() => _CopySectionState();
}

class _CopySectionState extends State<CopySection> {
  String? notice;

  @override
  void initState() {
    super.initState();
    widget.session.addListener(forget);
  }

  @override
  void dispose() {
    widget.session.removeListener(forget);
    super.dispose();
  }

  // The notice describes the last copy, not the files changed since.
  void forget() {
    if (notice != null) show(null);
  }

  void show(String? text) {
    if (mounted) setState(() => notice = text);
  }

  Future<void> save() => showDialog<void>(
    context: context,
    builder: (dialog) => ConfirmationDialog(
      title: 'Enregistrer une copie ?',
      content: const Text(
        'Le fichier OpenCarHistory.json contiendra les deux dossiers, avec les dates et les kilométrages. '
        'Les VIN et les plaques comparés n’y figurent pas.\n\n'
        'Choisis un emplacement local, sans dossier synchronisé. Effacer les dossiers ne supprimera pas cette copie.',
      ),
      action: 'Enregistrer',
      // The browser only accepts this directly after the tap.
      onConfirm: () {
        final result = widget.save(encodeFiles(widget.session.files));
        Navigator.pop(dialog);
        result.then(
          (done) => show(
            done
                ? 'Copie transmise à l’appareil. Vérifie que le fichier OpenCarHistory.json est bien présent.'
                : null,
          ),
          onError: (_) => show('La copie n’a pas pu être enregistrée.'),
        );
      },
    ),
  );

  Future<void> open() async {
    final List<PurchaseFile> files;
    try {
      final text = await widget.open();
      if (text == null) return;
      files = decodeFiles(text);
    } catch (_) {
      return show(
        'Ce fichier n’est pas une copie OpenCarHistory lisible par cette version. Rien n’a changé.',
      );
    }
    if (!mounted) return;
    final accepted =
        !widget.session.hasData ||
        await confirmChange(
          context,
          title: 'Ouvrir cette copie ?',
          message: 'Elle remplacera les deux dossiers affichés.',
          action: 'Remplacer les dossiers',
        );
    if (!mounted || !accepted) return;
    widget.session
      ..show(files)
      ..changed();
    show('Copie ouverte.');
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Copie des dossiers',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const Text(
        'Le navigateur peut supprimer tes dossiers enregistrés, par exemple Safari après sept jours d’utilisation sans ouvrir OpenCarHistory. '
        'Une copie dans un fichier permet de les retrouver, aussi dans un autre navigateur.',
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: widget.session.hasData ? save : null,
        icon: const Icon(Icons.save_alt),
        label: const Text('Enregistrer une copie'),
      ),
      OutlinedButton.icon(
        onPressed: open,
        icon: const Icon(Icons.folder_open),
        label: const Text('Ouvrir une copie'),
      ),
      if (notice case final text?)
        Semantics(liveRegion: true, child: Text(text)),
    ],
  );
}
