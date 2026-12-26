import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../apparence.dart';
import '../langues/textes.dart';
import '../symbole.dart';

/// Les licences de ce que l'application contient et n'a pas écrit. Lisibles
/// sans Internet.
class EcranLicences extends StatelessWidget {
  const EcranLicences({super.key});

  static const _apache = 'assets/licences/apache-2.0.txt';

  @override
  Widget build(BuildContext context) {
    final t = Textes.de(context);
    void ouvrir(String titre, List<String> fichiers) =>
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => _EcranTexte(titre, fichiers)),
        );
    Widget ligne(String titre, String detail, VoidCallback action) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(titre, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Text(detail),
      trailing: const Icone(Dessin.suite),
      onTap: action,
    );
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          Text(t.licences, style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 10),
          Text(t.licencesAide),
          const SizedBox(height: 12),
          ligne(
            t.licencesModeles,
            'MobileNet V3, BlazeFace (Google MediaPipe), Apache 2.0',
            () => ouvrir(t.licencesModeles, const [_apache]),
          ),
          ligne(
            'LiteRT',
            'Google, Apache 2.0',
            () => ouvrir('LiteRT', const [
              _apache,
              'assets/licences/litert.txt.gz',
            ]),
          ),
          ligne(
            police,
            'SIL Open Font License 1.1',
            () => ouvrir(police, const ['polices/OFL.txt']),
          ),
          ligne(
            t.licencesAutres,
            t.licencesAutresDetail,
            () => showLicensePage(
              context: context,
              applicationName: nomApplication,
            ),
          ),
        ],
      ),
    );
  }
}

class _EcranTexte extends StatefulWidget {
  const _EcranTexte(this.titre, this.fichiers);
  final String titre;
  final List<String> fichiers;

  @override
  State<_EcranTexte> createState() => _EcranTexteState();
}

class _EcranTexteState extends State<_EcranTexte> {
  /// Celui de LiteRT compte des milliers de paragraphes : construits un par un,
  /// au défilement.
  late final Future<List<String>> _paragraphes = _lire();

  Future<List<String>> _lire() async => [
    for (final fichier in widget.fichiers)
      ...(await _texte(fichier))
          .split(RegExp(r'\n\s*\n'))
          .map((p) => p.trim().replaceAll(RegExp(r'\s*\n\s*'), ' '))
          .where((p) => p.isNotEmpty),
  ];

  Future<String> _texte(String fichier) async {
    final octets = (await rootBundle.load(fichier)).buffer.asUint8List();
    return utf8.decode(
      fichier.endsWith('.gz') ? gzip.decode(octets) : octets,
      allowMalformed: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final petit = Theme.of(context).textTheme.bodySmall;
    return Scaffold(
      appBar: AppBar(title: Text(widget.titre)),
      body: FutureBuilder(
        future: _paragraphes,
        builder: (context, lu) => switch (lu.data) {
          null => const Center(child: CircularProgressIndicator()),
          final paragraphes => Scrollbar(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              itemCount: paragraphes.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(paragraphes[i], style: petit),
              ),
            ),
          ),
        },
      ),
    );
  }
}
