import 'package:flutter/material.dart';

import '../apparence.dart';
import '../carte.dart';
import '../tri.dart';
import 'accueil.dart';
import 'relecture.dart';

class EcranTri extends StatefulWidget {
  const EcranTri(this.tri, {super.key});
  final Tri tri;

  @override
  State<EcranTri> createState() => _EcranTriState();
}

class _EcranTriState extends State<EcranTri> {
  var _carte = GlobalKey<CarteState>();
  String? _affichee;

  Tri get tri => widget.tri;

  void _relire() => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => EcranRelecture(tri)),
      );

  @override
  Widget build(BuildContext context) {
    final photo = tri.courante;
    final liste = tri.liste;
    if (photo == null) return _fini(liste.length);
    // Une nouvelle clé par photo : la carte repart toujours du centre.
    if (_affichee != photo.id) {
      _affichee = photo.id;
      _carte = GlobalKey<CarteState>();
    }
    final petit = Theme.of(context).textTheme.bodySmall;
    final poidsPhoto = tri.poidsConnu(photo);
    final suivante = tri.suivante;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  const SizedBox(width: 48),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          jour(photo.date),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          [
                            if (poidsPhoto != null && poidsPhoto > 0)
                              'environ ${poids(poidsPhoto)}',
                            'encore ${tri.restantes} à voir',
                          ].join(', '),
                          textAlign: TextAlign.center,
                          style: petit,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: tri.peutAnnuler ? tri.annuler : null,
                    icon: const Icon(Icons.undo),
                    tooltip: 'Annuler le dernier choix',
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (suivante != null)
                      IgnorePointer(
                        key: ValueKey('dessous-${suivante.id}'),
                        child: Opacity(
                          opacity: .3,
                          child: Transform.scale(
                            scale: .96,
                            child: PhotoEncadree(
                              galerie: tri.galerie,
                              photo: suivante,
                            ),
                          ),
                        ),
                      ),
                    Semantics(
                      key: ValueKey('dessus-${photo.id}'),
                      image: true,
                      label: 'Photo du ${jour(photo.date)}',
                      child: Carte(
                        key: _carte,
                        galerie: tri.galerie,
                        photo: photo,
                        quandChoisi: tri.choisir,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (tri.restantes > 1)
                  TextButton(onPressed: tri.passer, child: const Text('Passer')),
                if (tri.partiel)
                  TextButton(
                    onPressed: tri.choisirPhotos,
                    child: const Text('Choisir d’autres photos'),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                spacing: 6,
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: boutonCouleur(rouge),
                      onPressed: () =>
                          _carte.currentState?.partir(supprimer: true),
                      icon: const Marque(croix: true, couleur: Colors.white),
                      label: const Text('Supprimer'),
                    ),
                  ),
                  Expanded(
                    child: FilledButton.icon(
                      style: boutonCouleur(bleu),
                      onPressed: () =>
                          _carte.currentState?.partir(supprimer: false),
                      icon: const Marque(croix: false, couleur: Colors.white),
                      label: const Text('Garder'),
                    ),
                  ),
                ],
              ),
            ),
            _bas(liste.length, petit),
          ],
        ),
      ),
    );
  }

  Widget _bas(int nombre, TextStyle? petit) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
          child: nombre == 0
              ? Center(
                  child: Text(
                    'Rien n’est supprimé tant que vous n’avez pas confirmé.',
                    textAlign: TextAlign.center,
                    style: petit,
                  ),
                )
              : Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${photos(nombre)} à supprimer, '
                        'environ ${poids(tri.poidsDe(tri.liste))}',
                      ),
                    ),
                    TextButton(
                      onPressed: _relire,
                      child: const Text('Vérifier'),
                    ),
                  ],
                ),
        ),
      );

  Widget _fini(int nombre) => PageMessage(
        titre: 'Tout est trié',
        textes: [
          nombre > 0
              ? 'Il reste à confirmer la suppression de ${photos(nombre)}.'
              : 'Aucune photo n’attend votre avis.',
        ],
        actions: [
          if (nombre > 0)
            FilledButton(
              style: boutonCouleur(rouge),
              onPressed: _relire,
              child: const Text('Vérifier et supprimer'),
            ),
          if (tri.partiel)
            TextButton(
              onPressed: tri.choisirPhotos,
              child: const Text('Choisir d’autres photos'),
            ),
          if (tri.peutAnnuler)
            TextButton(
              onPressed: tri.annuler,
              child: const Text('Annuler le dernier choix'),
            ),
        ],
      );
}
