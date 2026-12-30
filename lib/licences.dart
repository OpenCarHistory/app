import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'car.dart';
import 'public_link.dart';

/// Package name under which Flutter adds the repository's own LICENSE file to
/// the notices of the build.
const _project = 'opencarhistory';

class AboutButton extends StatelessWidget {
  const AboutButton({super.key});

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      icon: const Icon(Icons.info_outline),
      label: const Text('Licence et code source'),
      onPressed: () => Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => const AboutPage()),
      ),
    ),
  );
}

/// Everything here ships with the app. Only the two links need a network.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key, this.open});
  final ValueChanged<String>? open;

  @override
  Widget build(BuildContext context) {
    final title = Theme.of(context).textTheme.titleMedium;
    Widget link(PublicPage page) => switch (open) {
      final open? => PublicLink(page, open: open),
      null => PublicLink(page),
    };
    Widget notices(String label, {required bool project}) =>
        OutlinedButton.icon(
          icon: const Icon(Icons.description_outlined),
          label: Text(label),
          onPressed: () => Navigator.push<void>(
            context,
            MaterialPageRoute(builder: (_) => NoticesPage(project: project)),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('À propos')),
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
                  Text('OpenCarHistory', style: title),
                  const SizedBox(height: 8),
                  const Text(
                    'Copyright (C) 2026 contributeurs d’OpenCarHistory. Logiciel libre sous licence GNU AGPL, version 3 uniquement (AGPL-3.0-only). Tu peux l’utiliser, le modifier et le redistribuer selon les termes de cette licence.',
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'L’application est fournie sans aucune garantie, dans les limites prévues par la loi.',
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      notices('Lire la licence', project: true),
                      link(PublicPage.sourceCode),
                    ],
                  ),
                  const Divider(height: 32),
                  Text('Données du catalogue', style: title),
                  const SizedBox(height: 8),
                  Text(
                    'Source ${catalogEditions.map((e) => e.label).join(" et ")}, sous ${march2015.license}. Ces données gardent leur propre licence et ne sont pas couvertes par l’AGPL. L’application en reprend 11 champs, sans les espaces superflus. Les décimales de mars 2014 sont reprises sans le bruit d’arrondi de l’archive.',
                  ),
                  const SizedBox(height: 12),
                  link(PublicPage.ademe),
                  const Divider(height: 32),
                  Text('Avis de rappel', style: title),
                  const SizedBox(height: 8),
                  const Text(
                    'Source DGCCRF, RappelConso V2, sous Licence Ouverte 2.0. L’application en reprend huit champs, avec les numéros de réception et les dates de fabrication extraits du texte. La date de la copie est affichée dans « Vérifier les rappels ».',
                  ),
                  const SizedBox(height: 12),
                  link(PublicPage.rappelConso),
                  const Divider(height: 32),
                  Text('Composants tiers', style: title),
                  const SizedBox(height: 8),
                  const Text(
                    'Flutter, les paquets Dart et les polices gardent leurs propres licences. Leurs mentions sont fournies avec l’application, dans leur langue d’origine.',
                  ),
                  const SizedBox(height: 12),
                  notices('Voir les mentions', project: false),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Notices of the build, read from the copy bundled with the app. Flutter's own
/// licence page is not used because its wording is partly fixed in English.
class NoticesPage extends StatefulWidget {
  const NoticesPage({super.key, this.project = false});

  /// Show the project's licence instead of the list of components.
  final bool project;

  @override
  State<NoticesPage> createState() => _NoticesPageState();
}

class _NoticesPageState extends State<NoticesPage> {
  late Future<Map<String, List<LicenseEntry>>> notices = load();

  Future<Map<String, List<LicenseEntry>>> load() async {
    // Flutter's stream stays open without an error if the file cannot be read.
    final entries = await LicenseRegistry.licenses.toList().timeout(
      const Duration(seconds: 30),
    );
    final found = <String, List<LicenseEntry>>{};
    for (final entry in entries) {
      for (final name in entry.packages) {
        if ((name == _project) == widget.project) {
          (found[name] ??= []).add(entry);
        }
      }
    }
    if (found.isEmpty) throw StateError('No notice in this build');
    return found;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: notices,
    builder: (context, snapshot) {
      // A new attempt keeps the previous error until it ends.
      final done = snapshot.connectionState == ConnectionState.done;
      final found = snapshot.data;
      if (found != null && widget.project) {
        return _NoticeText('OpenCarHistory', found[_project]!);
      }
      return Scaffold(
        appBar: AppBar(title: const Text('Mentions')),
        body: SafeArea(
          child: !done
              ? const Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Chargement des mentions',
                  ),
                )
              : found == null
              ? _error()
              : _list(found),
        ),
      );
    },
  );

  Widget _error() => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Semantics(
        liveRegion: true,
        child: const Text(
          'Mentions indisponibles. Vérifie la connexion ou la copie hors ligne.',
        ),
      ),
      const SizedBox(height: 16),
      OutlinedButton(
        onPressed: () => setState(() {
          notices = load();
        }),
        child: const Text('Réessayer'),
      ),
    ],
  );

  Widget _list(Map<String, List<LicenseEntry>> found) {
    final names = found.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return ListView.builder(
      primary: true,
      itemCount: names.length,
      itemBuilder: (context, index) => ListTile(
        title: Text(names[index]),
        onTap: () => Navigator.push<void>(
          context,
          MaterialPageRoute(
            builder: (_) => _NoticeText(names[index], found[names[index]]!),
          ),
        ),
      ),
    );
  }
}

class _NoticeText extends StatefulWidget {
  const _NoticeText(this.name, this.entries);
  final String name;
  final List<LicenseEntry> entries;

  @override
  State<_NoticeText> createState() => _NoticeTextState();
}

class _NoticeTextState extends State<_NoticeText> {
  // Some components have hundreds of notices. Null separates two of them.
  late final paragraphs = <LicenseParagraph?>[
    for (final (index, entry) in widget.entries.indexed) ...[
      if (index > 0) null,
      ...entry.paragraphs,
    ],
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mentions')),
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660),
          child: ListView.builder(
            // Lets the keyboard scroll a page that has nothing to focus.
            primary: true,
            padding: const EdgeInsets.all(20),
            itemCount: paragraphs.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Text(
                  widget.name,
                  style: Theme.of(context).textTheme.titleMedium,
                );
              }
              final paragraph = paragraphs[index - 1];
              if (paragraph == null) return const Divider(height: 32);
              final centered =
                  paragraph.indent == LicenseParagraph.centeredIndent;
              return Padding(
                padding: EdgeInsetsDirectional.only(
                  top: 8,
                  start: centered ? 0 : 8.0 * paragraph.indent.clamp(0, 4),
                ),
                child: Text(
                  paragraph.text,
                  textAlign: centered ? TextAlign.center : null,
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
}
