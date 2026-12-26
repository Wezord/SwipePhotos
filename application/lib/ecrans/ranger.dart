import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../carte.dart';
import '../case_photo.dart';
import '../galerie.dart';
import '../image_photo.dart';
import '../langues/textes.dart';
import '../rangement.dart';
import '../symbole.dart';
import '../tri.dart';
import 'accueil.dart';

void ouvrirRangement(BuildContext context, Tri tri) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => EcranDossiers(tri)));

/// Le choix du dossier. Garde le [Rangement] ouvert pour les écrans suivants.
class EcranDossiers extends StatefulWidget {
  const EcranDossiers(this.tri, {super.key});
  final Tri tri;

  @override
  State<EcranDossiers> createState() => _EcranDossiersState();
}

class _EcranDossiersState extends State<EcranDossiers> {
  late final _rangement = Rangement(widget.tri);

  @override
  void dispose() {
    _rangement.dispose();
    super.dispose();
  }

  void _ouvrir(String chemin) => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => EcranRangement(_rangement, chemin)),
  );

  Future<void> _nouveau() async {
    final nom = await showDialog<String>(
      context: context,
      builder: (_) => _NouveauDossier(_rangement),
    );
    if (nom != null && mounted) _ouvrir(_rangement.creer(nom));
  }

  @override
  Widget build(BuildContext context) {
    final t = Textes.de(context);
    final textes = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: ListenableBuilder(
        listenable: _rangement,
        builder: (context, _) {
          final dossiers = _rangement.dossiers;
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            itemCount: dossiers.length + 3,
            itemBuilder: (context, i) => switch (i) {
              0 => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [
                    Text(t.ranger, style: textes.headlineLarge),
                    Text(t.rangerAide),
                  ],
                ),
              ),
              1 => LigneDossier(
                image: const Icone(Dessin.nouveau),
                titre: t.nouveauDossier,
                action: _nouveau,
              ),
              _ when i == dossiers.length + 2 => Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(t.rangerSansPlace, style: textes.bodySmall),
              ),
              _ => _dossier(context, dossiers[i - 2]),
            },
          );
        },
      ),
    );
  }

  Widget _dossier(BuildContext context, Dossier d) {
    final t = Textes.de(context);
    final enAttente = _rangement.liste(d.chemin).length;
    return LigneDossier(
      image: switch (d.derniere) {
        final p? => ImagePhoto(_rangement.galerie, p, cote: 256),
        null => const Icone(Dessin.dossier),
      },
      titre: d.nom,
      detail: enAttente > 0
          ? t.aDeplacer(enAttente)
          : d.nombre > 0
          ? t.nombre(Media.photo, d.nombre)
          : t.dossierVide,
      action: () => _ouvrir(d.chemin),
    );
  }
}

class LigneDossier extends StatelessWidget {
  const LigneDossier({
    super.key,
    required this.image,
    required this.titre,
    required this.action,
    this.detail,
  });

  final Widget image;
  final String titre;
  final String? detail;
  final VoidCallback action;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(vertical: 4),
    leading: Container(
      width: 52,
      height: 52,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: image,
    ),
    title: Text(titre, style: Theme.of(context).textTheme.titleMedium),
    subtitle: switch (detail) {
      final d? => Text(d),
      null => null,
    },
    trailing: const Icone(Dessin.suite),
    onTap: action,
  );
}

class _NouveauDossier extends StatefulWidget {
  const _NouveauDossier(this.rangement);
  final Rangement rangement;

  @override
  State<_NouveauDossier> createState() => _NouveauDossierState();
}

class _NouveauDossierState extends State<_NouveauDossier> {
  final _nom = TextEditingController();
  DefautNom? _defaut;

  @override
  void dispose() {
    _nom.dispose();
    super.dispose();
  }

  void _creer() {
    final defaut = widget.rangement.defaut(_nom.text);
    if (defaut != null) return setState(() => _defaut = defaut);
    Navigator.of(context).pop(_nom.text);
  }

  @override
  Widget build(BuildContext context) {
    final t = Textes.de(context);
    return AlertDialog(
      scrollable: true,
      title: Text(t.nouveauDossier),
      content: TextField(
        controller: _nom,
        autofocus: true,
        maxLength: 40,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: t.nomDuDossier,
          helperText: t.dossierDansImages,
          helperMaxLines: 3,
          errorText: switch (_defaut) {
            null => null,
            final d => t.defautNom(d),
          },
          errorMaxLines: 3,
        ),
        onChanged: (_) {
          if (_defaut != null) setState(() => _defaut = null);
        },
        onSubmitted: (_) => _creer(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.annuler),
        ),
        TextButton(onPressed: _creer, child: Text(t.creerEtCommencer)),
      ],
    );
  }
}

/// Une photo à la fois : à droite elle ira dans le dossier, à gauche elle reste
/// où elle est. Ni corbeille ni photo assombrie : rien ne disparaît ici.
class EcranRangement extends StatefulWidget {
  const EcranRangement(this.rangement, this.chemin, {super.key});
  final Rangement rangement;
  final String chemin;

  @override
  State<EcranRangement> createState() => _EcranRangementState();
}

class _EcranRangementState extends State<EcranRangement> {
  static const _marge = EdgeInsets.symmetric(horizontal: 18, vertical: 8);

  final _enVol = <({Photo photo, Offset depart, bool deplacer})>[];

  /// Une photo rappelée par « Annuler » passe devant.
  String? _rappelee;

  /// Un deuxième appui trop rapide viserait la photo suivante, à peine vue.
  DateTime _dernier = DateTime(0);

  Rangement get _rangement => widget.rangement;
  String get _nom => Dossier.nomDuChemin(widget.chemin);

  void _choisir(Photo photo, Offset depart, {required bool deplacer}) {
    if (!_rangement.choisir(widget.chemin, photo, deplacer: deplacer)) return;
    HapticFeedback.selectionClick();
    _dernier = DateTime.now();
    if (MediaQuery.disableAnimationsOf(context)) return;
    setState(
      () => _enVol.add((photo: photo, depart: depart, deplacer: deplacer)),
    );
  }

  void _bouton(Photo photo, {required bool deplacer}) {
    final attente = DateTime.now().difference(_dernier).inMilliseconds;
    if (attente >= 0 && attente < 250) return;
    _choisir(photo, Offset.zero, deplacer: deplacer);
  }

  void _annuler() =>
      setState(() => _rappelee = _rangement.annuler(widget.chemin)?.id);

  void _verifier() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => EcranVerifierRangement(_rangement, widget.chemin),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _rangement,
    builder: (context, _) {
      final aVoir = _rangement.aVoir(widget.chemin);
      final nombre = _rangement.liste(widget.chemin).length;
      if (aVoir.isEmpty) return _fini(nombre);
      final photo = aVoir.firstWhere(
        (p) => p.id == _rappelee,
        orElse: () => aVoir.first,
      );
      // Comme dans le tri : au-delà, le texte chasserait la photo.
      return MediaQuery.withClampedTextScaling(
        maxScaleFactor: (MediaQuery.sizeOf(context).height / 500).clamp(1.3, 2),
        child: Builder(
          builder: (context) => _photo(context, photo, aVoir, nombre),
        ),
      );
    },
  );

  Widget _photo(
    BuildContext context,
    Photo photo,
    List<Photo> aVoir,
    int nombre,
  ) {
    final t = Textes.de(context);
    final textes = Theme.of(context).textTheme;
    final couleurs = Theme.of(context).colorScheme;
    final galerie = _rangement.galerie;
    final suivante = aVoir.take(2).where((p) => p.id != photo.id).firstOrNull;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icone(Dessin.dossier),
                    tooltip: t.autreDossier,
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          t.versDossier(_nom),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textes.titleMedium,
                        ),
                        Text(
                          '${t.jour(photo.date)}, ${t.encoreAVoir(aVoir.length)}',
                          textAlign: TextAlign.center,
                          style: textes.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _rangement.peutAnnuler(widget.chemin)
                        ? _annuler
                        : null,
                    icon: const Icone(Dessin.annuler),
                    tooltip: t.annulerDernier,
                  ),
                ],
              ),
            ),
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
                              galerie: galerie,
                              photo: suivante,
                            ),
                          ),
                        ),
                      ),
                    ),
                  Semantics(
                    key: ValueKey('dessus-${photo.id}'),
                    image: true,
                    label: t.mediaDu(Media.photo, photo.date),
                    child: Carte(
                      galerie: galerie,
                      photo: photo,
                      marge: _marge,
                      rangement: true,
                      quandChoisi: (p, depart, {required supprimer}) =>
                          _choisir(p, depart, deplacer: !supprimer),
                      quandTouchee: () => agrandir(context, galerie, photo),
                    ),
                  ),
                  for (final v in _enVol)
                    Padding(
                      key: ObjectKey(v),
                      padding: _marge,
                      child: CarteQuiPart(
                        galerie: galerie,
                        photo: v.photo,
                        depart: v.depart,
                        supprimer: !v.deplacer,
                        rangement: true,
                        quandPartie: () => setState(() => _enVol.remove(v)),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(
                spacing: 6,
                children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: couleurs.surfaceContainerHighest,
                        foregroundColor: couleurs.onSurface,
                      ),
                      onPressed: () => _bouton(photo, deplacer: false),
                      child: Text(t.laisserIci),
                    ),
                  ),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _bouton(photo, deplacer: true),
                      icon: const Icone(Dessin.dossier),
                      label: Text(t.deplacer),
                    ),
                  ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
                child: nombre == 0
                    ? Center(
                        child: Text(
                          t.rienDeplaceSansAccord,
                          textAlign: TextAlign.center,
                          style: textes.bodySmall,
                        ),
                      )
                    : Row(
                        children: [
                          Expanded(child: Text(t.aDeplacer(nombre))),
                          TextButton(
                            onPressed: _verifier,
                            child: Text(t.verifier),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fini(int nombre) {
    final t = Textes.de(context);
    return PageMessage(
      titre: t.toutVuPourDossier,
      textes: [nombre > 0 ? t.aDeplacer(nombre) : t.rienAProposer(_nom)],
      actions: [
        if (nombre > 0)
          FilledButton(onPressed: _verifier, child: Text(t.verifier)),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.autreDossier),
        ),
        if (_rangement.peutAnnuler(widget.chemin))
          TextButton(onPressed: _annuler, child: Text(t.annulerDernier)),
      ],
    );
  }
}

/// Toutes les photos à déplacer, avant la confirmation du téléphone.
class EcranVerifierRangement extends StatefulWidget {
  const EcranVerifierRangement(this.rangement, this.chemin, {super.key});
  final Rangement rangement;
  final String chemin;

  @override
  State<EcranVerifierRangement> createState() => _EcranVerifierRangementState();
}

class _EcranVerifierRangementState extends State<EcranVerifierRangement> {
  Rangement get _rangement => widget.rangement;

  /// Celles de l'ouverture : une photo retirée garde sa place.
  late final _photos = _rangement.liste(widget.chemin);

  /// Celles du déplacement en cours : l'écran ne change pas avant le bilan.
  List<Photo>? _enCours;

  Future<void> _deplacer(List<Photo> photos) async {
    // Le message d'un essai raté cacherait les boutons du bilan.
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    _enCours = photos;
    final faites = await _rangement.deplacer(widget.chemin, photos);
    if (!mounted) return;
    if (faites.isEmpty) {
      setState(() => _enCours = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _rangement.incertain
                ? Textes.de(context).deplacementIncertain
                : Textes.de(context).rienDeplace,
          ),
        ),
      );
      return;
    }
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => EcranRange(
          widget.chemin,
          nombre: faites.length,
          restees: photos.length - faites.length,
          encore: _rangement.aVoir(widget.chemin).isNotEmpty,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _rangement,
    builder: (context, _) {
      final t = Textes.de(context);
      final textes = Theme.of(context).textTheme;
      final liste = _enCours ?? _rangement.liste(widget.chemin);
      final ids = {for (final p in liste) p.id};
      final occupe = _rangement.occupe;
      return PopScope(
        canPop: !occupe,
        child: Scaffold(
          appBar: AppBar(),
          body: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                sliver: SliverList.list(
                  children: [
                    Text(
                      liste.isEmpty
                          ? t.rienADeplacer
                          : t.photosVers(
                              liste.length,
                              Dossier.nomDuChemin(widget.chemin),
                            ),
                      style: textes.headlineLarge,
                    ),
                    const SizedBox(height: 10),
                    Text(t.verifierRangementAide),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverGrid.builder(
                  gridDelegate: grillePhotos,
                  itemCount: _photos.length,
                  itemBuilder: (_, i) {
                    final p = _photos[i];
                    final part = ids.contains(p.id);
                    return CasePhoto(
                      key: ValueKey(p.id),
                      galerie: _rangement.galerie,
                      photo: p,
                      active: !occupe,
                      coin: part ? const Icone(Dessin.dossier) : null,
                      mot: part ? t.laisserIci : t.resteIci,
                      action: part
                          ? t.laisserIciDu(p.date)
                          : t.deplacerDu(p.date),
                      quandTouchee: () =>
                          _rangement.choisir(widget.chemin, p, deplacer: !part),
                    );
                  },
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  FilledButton(
                    onPressed: liste.isEmpty || occupe || _enCours != null
                        ? null
                        : () => _deplacer(liste),
                    child: Text(
                      occupe
                          ? switch (_rangement.avance) {
                              null => t.attenteTelephone,
                              (:final faites, :final total) =>
                                t.deplacementEnCours(faites, total),
                            }
                          : liste.isEmpty
                          ? t.deplacer
                          : t.deplacerNombre(liste.length),
                    ),
                  ),
                  Text(
                    t.confirmationTelephone,
                    textAlign: TextAlign.center,
                    style: textes.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// « 4 photos dans « Vacances » ».
class EcranRange extends StatelessWidget {
  const EcranRange(
    this.chemin, {
    super.key,
    required this.nombre,
    required this.restees,
    required this.encore,
  });

  final String chemin;
  final int nombre;
  final int restees;

  /// Il reste des photos à proposer pour ce dossier.
  final bool encore;

  @override
  Widget build(BuildContext context) {
    final t = Textes.de(context);
    final nom = Dossier.nomDuChemin(chemin);
    // Cet écran a remplacé la vérification : dessous, le rangement, puis les
    // dossiers.
    void reculer(int pages) {
      final navigateur = Navigator.of(context);
      for (var i = 0; i < pages; i++) {
        navigateur.pop();
      }
    }

    return PageMessage(
      titre: t.photosDans(nombre, nom),
      textes: [
        if (restees > 0) t.pasDeplacees(restees),
        t.rangerSansPlace,
        t.dossierSauvegarde,
      ],
      actions: [
        if (encore)
          FilledButton(
            onPressed: () => reculer(1),
            child: Text(t.continuerAvec(nom)),
          ),
        TextButton(onPressed: () => reculer(2), child: Text(t.autreDossier)),
        TextButton(onPressed: () => reculer(3), child: Text(t.terminer)),
      ],
    );
  }
}
