import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../apparence.dart';
import '../apprentissage.dart';
import '../carte.dart';
import '../conseils.dart';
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
import 'periode.dart';
import 'ranger.dart';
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

  /// Le groupe affiché, ses choix dans l'ordre où ils sont faits, et la photo
  /// demandée par sa vignette. Rien n'est enregistré avant le dernier choix.
  String? _cleGroupe;
  var _choixGroupe = <String, bool>{};
  String? _visee;

  /// Un premier swipe suffit : les photos sans choix restent alors gardées.
  bool _swipe = false;
  bool _ensemble = false;

  /// Le dernier groupe terminé : « Annuler » y revient photo par photo.
  ({String cle, Map<String, bool> choix})? _groupeFini;

  static String? _cle(List<Photo>? groupe) =>
      groupe == null ? null : [for (final p in groupe) p.id].join(' ');

  void _suivreGroupe(List<Photo>? groupe) {
    final cle = _cle(groupe);
    if (cle == _cleGroupe) return;
    _cleGroupe = cle;
    // Une photo du groupe a pu disparaître : garder les choix des autres.
    final ids = {for (final p in groupe ?? const <Photo>[]) p.id};
    _choixGroupe = {
      for (final MapEntry(:key, :value) in _choixGroupe.entries)
        if (ids.contains(key)) key: value,
    };
    _visee = null;
    if (_choixGroupe.isEmpty) _ensemble = _swipe = false;
  }

  /// Autour de la photo, comprise dans la zone à faire glisser.
  static const _marge = EdgeInsets.symmetric(horizontal: 18, vertical: 8);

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

  /// Le conseil affiché, et le nombre de choix faits quand il est apparu : il
  /// part au suivant.
  Conseil? _conseil;
  int _momentDuConseil = -1;
  int _moment = 0;
  bool _vientDEcarter = false;

  void _avancer({bool ecartee = false}) {
    _moment++;
    _vientDEcarter = ecartee;
  }

  /// Un conseil jamais montré qui convient à ce qui est à l'écran.
  Conseil? _conseilDuMoment() {
    if (tri.media == Media.video) return null;
    if (_momentDuConseil == _moment) return _conseil;
    final conseils = AccesConseils.de(context);
    bool nouveau(Conseil c) => !conseils.vu(c);
    final c = tri.groupe != null
        ? Conseil.semblables
        : tri.suggestion != null
        ? Conseil.suggestion
        : _vientDEcarter && nouveau(Conseil.liste)
        ? Conseil.liste
        : nouveau(Conseil.ranger) && tri.gardees.length >= 5
        ? Conseil.ranger
        : null;
    if (c == null || !nouveau(c)) return null;
    conseils.noter(c);
    _momentDuConseil = _moment;
    return _conseil = c;
  }

  Tri get tri => widget.tri;
  Textes get t => Textes.de(context);

  void _choisir(Photo photo, Offset depart, {required bool supprimer}) {
    final groupe = tri.groupe;
    if (groupe == null) {
      if (!tri.choisir(photo, supprimer: supprimer)) return;
    } else if (!_marquer(groupe, photo, supprimer: supprimer)) {
      return;
    }
    _avancer(ecartee: supprimer && groupe == null);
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

  /// Note un choix dans le groupe, et l'enregistre avec le dernier.
  bool _marquer(List<Photo> groupe, Photo photo, {required bool supprimer}) {
    if (tri.occupe) return false;
    final choix = {..._choixGroupe}
      ..remove(photo.id) // le plus récent en dernier, pour « Annuler »
      ..[photo.id] = supprimer;
    if (choix.length == groupe.length) {
      return _enregistrerGroupe(
        groupe,
        gardeesDuGroupe(groupe, choix, seulement: false),
        choix,
      );
    }
    setState(() {
      _choixGroupe = choix;
      _visee = null;
      _swipe = true;
    });
    return true;
  }

  bool _enregistrerGroupe(
    List<Photo> groupe,
    Set<String> gardees,
    Map<String, bool> choix,
  ) {
    final cle = _cle(groupe)!;
    if (!tri.choisirGroupe(groupe, gardees)) return false;
    _groupeFini = (cle: cle, choix: choix);
    return true;
  }

  void _passer() {
    _avancer();
    tri.passer();
  }

  void _melanger() {
    _avancer();
    tri.melangees ? tri.remettreParDate() : tri.melanger();
  }

  void _annuler() {
    _avancer();
    if (tri.groupe != null && _choixGroupe.isNotEmpty) {
      return setState(() {
        final derniere = _choixGroupe.keys.last;
        _choixGroupe = {..._choixGroupe}..remove(derniere);
        _visee = derniere;
        if (_choixGroupe.isEmpty) _swipe = false;
      });
    }
    tri.annuler();
    final fini = _groupeFini;
    _groupeFini = null;
    if (fini == null || _cle(tri.groupe) != fini.cle) return;
    setState(() {
      _suivreGroupe(tri.groupe);
      if (fini.choix.isEmpty) return;
      _visee = fini.choix.keys.last;
      _choixGroupe = {...fini.choix}..remove(_visee);
      _swipe = true;
    });
  }

  /// Les boutons de la grille, pour tout le groupe d'un coup.
  void _choisirGroupe(List<Photo> groupe, Set<String> gardees) {
    if (_pause?.isActive ?? false) return;
    if (!_enregistrerGroupe(groupe, gardees, const {})) return;
    _avancer();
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
    final groupe = tri.groupe;
    _suivreGroupe(groupe);
    final photo = groupe == null ? tri.courante : _photoDuGroupe(groupe);
    final liste = tri.liste;
    if (photo == null) {
      final ailleurs = tri.aTrierEnTout;
      return switch (_nomPeriode) {
        final p? when ailleurs > 0 => _periodeFinie(liste.length, p, ailleurs),
        _ => _fini(liste.length),
      };
    }
    // Cet écran ne défile pas : au-delà, le texte chasserait la photo.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: (MediaQuery.sizeOf(context).height / 500).clamp(1.3, 2),
      child: Builder(builder: (context) => _photo(context, photo, liste)),
    );
  }

  List<Photo> _aChoisir(List<Photo> groupe) => [
    for (final p in groupe)
      if (!_choixGroupe.containsKey(p.id)) p,
  ];

  Photo _photoDuGroupe(List<Photo> groupe) =>
      groupe.where((p) => p.id == _visee).firstOrNull ??
      _aChoisir(groupe).firstOrNull ??
      groupe.first;

  Widget _photo(BuildContext context, Photo photo, List<Photo> liste) {
    final petit = Theme.of(context).textTheme.bodySmall;
    final couleurs = Theme.of(context).colorScheme;
    final poidsPhoto = tri.poidsConnu(photo);
    final groupe = tri.groupe;
    final ensemble = groupe != null && _ensemble;
    final suivante = groupe == null
        ? tri.suivante
        : _aChoisir(groupe).where((p) => p.id != photo.id).firstOrNull;
    final avis = groupe == null ? null : tri.avis(groupe);
    final raison = groupe == null ? tri.suggestion : null;
    final serre =
        MediaQuery.sizeOf(context).height <
        MediaQuery.textScalerOf(context).scale(520);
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
                    icon: const Icone(Dessin.vosPhotos),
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
                          ensemble
                              ? t.glisserChacune
                              : [
                                  if (groupe != null)
                                    majuscule(
                                      t.photoSur(
                                        groupe.indexOf(photo) + 1,
                                        groupe.length,
                                      ),
                                    ),
                                  if (photo.estVideo)
                                    t.jour(photo.date)
                                  else if (poidsPhoto != null && poidsPhoto > 0)
                                    t.environ(poidsPhoto),
                                  if (groupe == null)
                                    t.encoreAVoir(tri.restantes),
                                ].join(', '),
                          textAlign: TextAlign.center,
                          style: petit,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: tri.peutAnnuler || _choixGroupe.isNotEmpty
                        ? _annuler
                        : null,
                    icon: const Icone(Dessin.annuler),
                    tooltip: t.annulerDernier,
                  ),
                ],
              ),
            ),
            if (ensemble)
              Expanded(
                child: VueGroupe(
                  key: ValueKey('groupe-${[for (final p in groupe) p.id]}'),
                  galerie: tri.galerie,
                  groupe: groupe,
                  avis: avis,
                  quandChoisi: (gardees) => _choisirGroupe(groupe, gardees),
                  quandSepare: () => setState(() => _ensemble = false),
                  choix: _choixGroupe,
                  seulement: !_swipe,
                  quandGlissee: (p, {required supprimer}) {
                    if (_marquer(groupe, p, supprimer: supprimer)) {
                      HapticFeedback.selectionClick();
                    }
                  },
                  quandMarquee: (p, supprimer) => setState(() {
                    _choixGroupe = {..._choixGroupe}..remove(p.id);
                    if (supprimer != null) _choixGroupe[p.id] = supprimer;
                  }),
                ),
              )
            else ...[
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (suivante != null)
                      IgnorePointer(
                        key: ValueKey('dessous-${suivante.id}'),
                        child: Padding(
                          padding: _marge,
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
                      ),
                    Semantics(
                      key: ValueKey('dessus-${photo.id}'),
                      image: true,
                      label: t.mediaDu(tri.media, photo.date),
                      child: Carte(
                        galerie: tri.galerie,
                        photo: photo,
                        marge: _marge,
                        quandChoisi: _choisir,
                        quandTouchee: () => _ouvrir(photo),
                      ),
                    ),
                    for (final v in _enVol)
                      Padding(
                        key: ObjectKey(v),
                        padding: _marge,
                        child: CarteQuiPart(
                          galerie: tri.galerie,
                          photo: v.photo,
                          depart: v.depart,
                          supprimer: v.supprimer,
                          quandPartie: () => setState(() => _enVol.remove(v)),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            AlertePanne(tri),
            if (!ensemble) ...[
              if (groupe != null) ...[
                BandeGroupe(
                  galerie: tri.galerie,
                  groupe: groupe,
                  actuelle: photo,
                  choix: _choixGroupe,
                  quandTouchee: (p) => setState(() => _visee = p.id),
                ),
                // Un conseil seulement : rien n'est choisi à la place de la
                // personne. Sur un petit écran en grand texte, il cède la place
                // à la photo et reste sur la vue d'ensemble.
                if (avis != null && !serre)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      t.avisPhrase(avis, groupe.indexOf(photo)),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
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
                        TextSpan(text: t.raison(photo.type, raison)),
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
                  if (groupe != null)
                    TextButton(
                      onPressed: () => setState(() => _ensemble = true),
                      child: Text(t.voirEnsemble(groupe.length)),
                    ),
                  if (tri.peutPasser)
                    TextButton(onPressed: _passer, child: Text(t.passer)),
                  // Un groupe commencé se termine d'abord : ses choix ne sont
                  // pas encore enregistrés.
                  if (tri.media == Media.photo &&
                      _choixGroupe.isEmpty &&
                      (groupe == null || !serre)) ...[
                    if (tri.peutPasser)
                      TextButton(
                        onPressed: _melanger,
                        child: Text(tri.melangees ? t.parDate : t.melanger),
                      ),
                    TextButton(
                      onPressed: () => ouvrirPeriode(context, tri),
                      child: Text(_nomPeriode ?? t.periode),
                    ),
                  ],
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
                        icon: Marque(
                          supprimer: true,
                          couleur: couleurs.onSurface,
                          fond: couleurs.surfaceContainerHighest,
                        ),
                        label: Text(t.supprimer),
                      ),
                    ),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _bouton(photo, supprimer: false),
                        icon: Marque(
                          supprimer: false,
                          couleur: couleurs.onPrimary,
                          fond: couleurs.primary,
                        ),
                        label: Text(t.garder),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (_conseilDuMoment() case final c?)
              _bandeau(c)
            else
              _bas(liste.length, petit),
          ],
        ),
      ),
    );
  }

  /// À la place de la barre du bas, sans rien arrêter.
  Widget _bandeau(Conseil c) {
    final (titre, texte) = t.conseil(c);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 72),
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '$titre ',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(text: texte),
                  ],
                ),
              ),
            ),
            if (c == Conseil.ranger)
              TextButton(
                onPressed: () => ouvrirRangement(context, tri),
                child: Text(t.essaiRanger),
              ),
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

  /// « Août 2025 », ou nul si toute la galerie est à trier.
  String? get _nomPeriode => switch (tri.periode) {
    null => null,
    final p => majuscule(t.nomPeriode(p)),
  };

  /// La période choisie est triée, mais pas le reste de la galerie.
  Widget _periodeFinie(int nombre, String periode, int ailleurs) => PageMessage(
    titre: t.periodeTriee(periode),
    textes: [
      if (nombre > 0) t.triFiniTexte(tri.media, nombre),
      t.resteAilleurs(ailleurs),
    ],
    actions: [
      if (nombre > 0)
        FilledButton(onPressed: _relire, child: Text(t.verifierEtSupprimer)),
      FilledButton(
        style: nombre > 0
            ? FilledButton.styleFrom(
                backgroundColor: Theme.of(
                  context,
                ).colorScheme.surfaceContainerHighest,
                foregroundColor: Theme.of(context).colorScheme.onSurface,
              )
            : null,
        onPressed: () => ouvrirPeriode(context, tri),
        child: Text(t.autrePeriode),
      ),
      TextButton(
        onPressed: () => tri.choisirPeriode(null),
        child: Text(t.trierToute),
      ),
      TextButton(onPressed: _mesPhotos, child: Text(t.vos(tri.media))),
      if (tri.peutAnnuler)
        TextButton(onPressed: _annuler, child: Text(t.annulerDernier)),
    ],
  );

  Widget _fini(int nombre) => PageMessage(
    titre: t.triFini(tri.media),
    textes: [t.triFiniTexte(tri.media, nombre)],
    actions: [
      if (nombre > 0)
        FilledButton(onPressed: _relire, child: Text(t.verifierEtSupprimer)),
      if (nombre == 0) PropositionVideos(tri),
      if (tri.partiel)
        TextButton(
          onPressed: tri.choisirPhotos,
          child: Text(t.choisirAutres(tri.media)),
        ),
      if (tri.media == Media.photo)
        TextButton(
          onPressed: () => ouvrirRangement(context, tri),
          child: Text(t.ranger),
        ),
      TextButton(onPressed: _mesPhotos, child: Text(t.vos(tri.media))),
      if (tri.peutAnnuler)
        TextButton(onPressed: _annuler, child: Text(t.annulerDernier)),
    ],
  );
}
