import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../apparence.dart';
import '../apprentissage.dart';
import '../carte.dart';
import '../galerie.dart';
import '../image_photo.dart';
import '../langues/textes.dart';
import '../lecteur.dart';
import '../symbole.dart';
import '../tri.dart';
import 'accueil.dart';
import 'groupe.dart';
import 'habitudes.dart';
import 'mes_photos.dart';
import 'relecture.dart';
import 'videos.dart';

class EcranTri extends StatefulWidget {
  const EcranTri(this.tri, {super.key, this.depuisLaListe = false});
  final Tri tri;

  /// « Vos vidéos » est juste en dessous.
  final bool depuisLaListe;

  @override
  State<EcranTri> createState() => _EcranTriState();
}

class _EcranTriState extends State<EcranTri> {
  /// Les cartes déjà choisies, le temps de leur animation.
  final _enVol = <({Photo photo, Offset depart, bool supprimer})>[];
  bool _questionOuverte = false;

  /// Un deuxième appui trop rapide viserait la photo suivante, à peine vue.
  Timer? _pause;

  @override
  void dispose() {
    _pause?.cancel();
    super.dispose();
  }

  void _bouton(Photo photo, {required bool supprimer}) {
    if (_pause?.isActive ?? false) return;
    _choisir(photo, Offset.zero, supprimer: supprimer);
  }

  Tri get tri => widget.tri;
  Textes get t => Textes.de(context);

  void _choisir(Photo photo, Offset depart, {required bool supprimer}) {
    if (!tri.choisir(photo, supprimer: supprimer)) return;
    HapticFeedback.selectionClick();
    _pause = Timer(const Duration(milliseconds: 250), () {});
    if (!MediaQuery.disableAnimationsOf(context)) {
      setState(
        () => _enVol.add((photo: photo, depart: depart, supprimer: supprimer)),
      );
    }
    final type = tri.question;
    if (type != null) _demander(type);
  }

  void _choisirGroupe(List<Photo> groupe, Set<String> gardees) {
    if (_pause?.isActive ?? false) return;
    if (!tri.choisirGroupe(groupe, gardees)) return;
    HapticFeedback.selectionClick();
    _pause = Timer(const Duration(milliseconds: 250), () {});
  }

  Future<void> _demander(TypePhoto type) async {
    if (_questionOuverte) return;
    _questionOuverte = true;
    final c = tri.comptage(type);
    final oui = await showModalBottomSheet<bool>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(
                t.questionTitre(type),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(t.questionTexte(type, c)),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(t.questionOui),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(t.questionNon),
              ),
            ],
          ),
        ),
      ),
    );
    _questionOuverte = false;
    // Le bouton retour ferme sans répondre : la question reviendra.
    if (oui != null) tri.repondre(type, oui ? Reponse.oui : Reponse.non);
  }

  void _habitudes() => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => EcranHabitudes(tri)));

  void _mesPhotos() {
    final pages = Navigator.of(context);
    if (widget.depuisLaListe) return pages.pop();
    final page = MaterialPageRoute<void>(builder: (_) => EcranMesPhotos(tri));
    // Les vidéos s'ouvrent depuis les photos : « Retour » doit y ramener.
    tri.media == Media.video ? pages.pushReplacement(page) : pages.push(page);
  }

  void _ouvrir(Photo photo) => photo.estVideo
      ? lireVideo(
          context,
          tri,
          photo,
          choisir: (s) => _choisir(photo, Offset.zero, supprimer: s),
        )
      : agrandir(context, tri.galerie, photo);

  void _relire() => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => EcranRelecture(tri)));

  @override
  Widget build(BuildContext context) {
    final photo = tri.courante;
    final liste = tri.liste;
    if (photo == null) return _fini(liste.length);
    // Cet écran ne défile pas : au-delà, le texte chasserait la photo.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: (MediaQuery.sizeOf(context).height / 500).clamp(1.3, 2),
      child: Builder(builder: (context) => _photo(context, photo, liste)),
    );
  }

  Widget _photo(BuildContext context, Photo photo, List<Photo> liste) {
    final petit = Theme.of(context).textTheme.bodySmall;
    final couleurs = Theme.of(context).colorScheme;
    final poidsPhoto = tri.poidsConnu(photo);
    final suivante = tri.suivante;
    final groupe = tri.groupe;
    final raison = groupe == null ? tri.suggestion : null;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: _mesPhotos,
                    icon: const Icon(Icons.grid_view),
                    tooltip: t.vos(tri.media),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          photo.estVideo
                              ? titreVideo(t, photo, poidsPhoto)
                              : groupe == null
                              ? t.jour(photo.date)
                              : t.photosSemblables(groupe.length),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          groupe != null
                              ? t.choisissezGardees
                              : [
                                  if (photo.estVideo)
                                    t.jour(photo.date)
                                  else if (poidsPhoto != null && poidsPhoto > 0)
                                    t.environ(poidsPhoto),
                                  t.encoreAVoir(tri.restantes),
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
                    tooltip: t.annulerDernier,
                  ),
                ],
              ),
            ),
            if (groupe != null)
              Expanded(
                child: VueGroupe(
                  key: ValueKey('groupe-${[for (final p in groupe) p.id]}'),
                  galerie: tri.galerie,
                  groupe: groupe,
                  conseillee: tri.conseillee(groupe),
                  quandChoisi: (gardees) => _choisirGroupe(groupe, gardees),
                  quandSepare: tri.separer,
                ),
              )
            else ...[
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
                        label: t.mediaDu(tri.media, photo.date),
                        child: Carte(
                          galerie: tri.galerie,
                          photo: photo,
                          quandChoisi: _choisir,
                          quandTouchee: () => _ouvrir(photo),
                        ),
                      ),
                      for (final v in _enVol)
                        CarteQuiPart(
                          key: ObjectKey(v),
                          galerie: tri.galerie,
                          photo: v.photo,
                          depart: v.depart,
                          supprimer: v.supprimer,
                          quandPartie: () => setState(() => _enVol.remove(v)),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            AlertePanne(tri),
            if (groupe == null) ...[
              if (raison != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${t.suggestion} ',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(text: t.suggestionRaison(photo.type, raison)),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  if (raison != null)
                    TextButton(onPressed: _habitudes, child: Text(t.corriger)),
                  if (tri.restantes > 1)
                    TextButton(onPressed: tri.passer, child: Text(t.passer)),
                  if (tri.partiel)
                    TextButton(
                      onPressed: tri.choisirPhotos,
                      child: Text(t.choisirAutres(tri.media)),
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
                        style: FilledButton.styleFrom(
                          backgroundColor: couleurs.surfaceContainerHighest,
                          foregroundColor: couleurs.onSurface,
                        ),
                        onPressed: () => _bouton(photo, supprimer: true),
                        icon: Symbole(
                          couleur: couleurs.onSurface,
                          fond: couleurs.surfaceContainerHighest,
                        ),
                        label: Text(t.supprimer),
                      ),
                    ),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _bouton(photo, supprimer: false),
                        icon: Marque(croix: false, couleur: couleurs.onPrimary),
                        label: Text(t.garder),
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
                t.rienSansConfirmation,
                textAlign: TextAlign.center,
                style: petit,
              ),
            )
          : Row(
              children: [
                Expanded(
                  child: Text(
                    t.listeEnCours(tri.media, nombre, tri.poidsDe(tri.liste)),
                  ),
                ),
                TextButton(onPressed: _relire, child: Text(t.verifier)),
              ],
            ),
    ),
  );

  Widget _fini(int nombre) => PageMessage(
    titre: t.triFini(tri.media),
    textes: [t.triFiniTexte(tri.media, nombre)],
    actions: [
      if (nombre > 0)
        FilledButton(
          style: boutonCouleur(rouge),
          onPressed: _relire,
          child: Text(t.verifierEtSupprimer),
        ),
      if (nombre == 0) PropositionVideos(tri),
      if (tri.partiel)
        TextButton(
          onPressed: tri.choisirPhotos,
          child: Text(t.choisirAutres(tri.media)),
        ),
      TextButton(onPressed: _mesPhotos, child: Text(t.vos(tri.media))),
      if (tri.peutAnnuler)
        TextButton(onPressed: tri.annuler, child: Text(t.annulerDernier)),
    ],
  );
}
