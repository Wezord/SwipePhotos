import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../apparence.dart';
import '../case_photo.dart';
import '../galerie.dart';
import '../langues/textes.dart';
import '../lecteur.dart';
import '../symbole.dart';
import '../tri.dart';
import 'accueil.dart';
import 'corbeille.dart';
import 'videos.dart';

/// Dernier contrôle avant la suppression.
class EcranRelecture extends StatefulWidget {
  const EcranRelecture(this.tri, {super.key});
  final Tri tri;

  @override
  State<EcranRelecture> createState() => _EcranRelectureState();
}

class _EcranRelectureState extends State<EcranRelecture> {
  // Figée à l'ouverture : une photo gardée reste visible, on peut se raviser.
  late final List<Photo> _photos = widget.tri.media == Media.photo
      ? widget.tri.liste
      // Les plus lourdes d'abord, comme dans le tri.
      : (widget.tri.liste..sort(
          (a, b) => (tri.poidsConnu(b) ?? 0).compareTo(tri.poidsConnu(a) ?? 0),
        ));

  final _defilement = ScrollController();
  bool _toutVu = false;

  /// Seules les photos dont l'aperçu a été affiché peuvent partir.
  final _affichees = <String>{};

  Tri get tri => widget.tri;
  Textes get t => Textes.de(context);

  @override
  void dispose() {
    _defilement.dispose();
    super.dispose();
  }

  void _voirLaSuite() {
    final p = _defilement.position;
    final cible = min(p.pixels + p.viewportDimension * .8, p.maxScrollExtent);
    if (MediaQuery.disableAnimationsOf(context)) {
      _defilement.jumpTo(cible);
    } else {
      _defilement.animateTo(
        cible,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  /// Google : supprimer depuis la galerie du téléphone « peut » supprimer aussi
  /// la copie sauvegardée. https://support.google.com/photos/answer/14216276
  /// Rien n'y est dit des autres applications ; des testeurs voient la copie rester.
  Future<bool> _prevenir() async =>
      tri.dejaSupprime ||
      (await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(t.sauvegardeTitre(tri.media)),
              content: SingleChildScrollView(
                child: Text(t.sauvegardeTexte(tri.media)),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(t.annuler),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(t.sauvegardeCompris),
                ),
              ],
            ),
          ) ??
          false);

  Future<void> _supprimer() async {
    if (!await _prevenir() || !mounted) return;
    final bilan = await tri.supprimer(
      _photos.where((p) => _affichees.contains(p.id)).toList(),
    );
    if (!mounted) return;
    if (bilan.nombre > 0 || bilan.incertaines > 0 || bilan.dernieres > 0) {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => EcranBilan(tri, bilan)),
      );
      return;
    }
    final message = bilan.memoireEnPanne
        ? t.echecMemoire
        : bilan.erreur
        ? t.echecSuppression
        : bilan.restees > 0
        ? t.rienSupprimeListe
        : t.introuvables(tri.media);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: tri,
    builder: (context, _) {
      // Seulement les photos montrées ici : on ne supprime que ce qui a été relu.
      final cochees = _photos.where(tri.aSupprimer).toList();
      final liste = _toutVu
          ? cochees.where((p) => _affichees.contains(p.id)).toList()
          : cochees;
      final cachees = cochees.length - liste.length;
      final n = liste.length;
      final dernieres = tri.dernieresDeLeurGroupe(liste).length;
      final textes = Theme.of(context).textTheme;
      return PopScope(
        canPop: !tri.occupe,
        child: Scaffold(
          appBar: AppBar(),
          body: JusquAuBout(
            quandVu: () => setState(() => _toutVu = true),
            child: CustomScrollView(
              controller: _defilement,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                  sliver: SliverList.list(
                    children: [
                      Text(
                        t.relectureTitre(tri.media, n),
                        style: textes.headlineLarge,
                      ),
                      const SizedBox(height: 10),
                      Text(t.relectureAide(tri.media)),
                    ],
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  sliver: SliverGrid.builder(
                    gridDelegate: grillePhotos,
                    itemCount: _photos.length,
                    itemBuilder: (_, i) => _case(_photos[i]),
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  FilledButton(
                    style: _toutVu ? boutonCouleur(rouge) : null,
                    onPressed: n == 0 || tri.occupe
                        ? null
                        : _toutVu
                        ? _supprimer
                        : _voirLaSuite,
                    child: Text(
                      n > 0 && !_toutVu
                          ? t.voirLaSuite
                          : tri.occupe
                          ? t.attenteTelephone
                          : n > 0
                          ? t.supprimerNombre(tri.media, n, tri.poidsDe(liste))
                          : t.supprimer,
                    ),
                  ),
                  AlertePanne(tri),
                  if (dernieres > 0)
                    Text(
                      t.dernieresCopies(dernieres),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  if (liste.any(tri.illisible)) RappelIllisibles(tri, liste),
                  if (cachees > 0)
                    Text(
                      t.pasAffichees(tri.media, cachees),
                      textAlign: TextAlign.center,
                    ),
                  Text(
                    _toutVu ? t.versLaCorbeille(n) : t.regardezTout,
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

  Widget _case(Photo photo) {
    final supprimer = tri.aSupprimer(photo);
    return CasePhoto(
      galerie: tri.galerie,
      photo: photo,
      active: !tri.occupe,
      entouree: !supprimer,
      coin: supprimer
          ? const Marque(
              supprimer: true,
              couleur: encreClaire,
              fond: Colors.white,
              taille: 18,
            )
          : null,
      icone: supprimer
          ? null
          : const Marque(supprimer: false, couleur: bleu, fond: Colors.white),
      mot: supprimer ? t.garder : majuscule(t.gardees(1)),
      action: supprimer
          ? t.garderDu(tri.media, photo.date)
          : t.supprimerDu(tri.media, photo.date),
      quandAffichee: () {
        if (_affichees.add(photo.id)) setState(() {});
      },
      quandTouchee: () => tri.changer(photo, supprimer: !supprimer),
      octets: tri.poidsConnu(photo),
      quandOuverte: photo.estVideo
          ? () => lireVideo(
              context,
              tri,
              photo,
              choisir: (s) => tri.changer(photo, supprimer: s),
            )
          : null,
    );
  }
}

class EcranBilan extends StatelessWidget {
  const EcranBilan(this.tri, this.bilan, {super.key});
  final Tri tri;
  final Bilan bilan;

  @override
  Widget build(BuildContext context) {
    final t = Textes.de(context);
    return PageMessage(
      titre: bilan.nombre > 0
          ? t.bilanTitre(bilan.octets)
          : bilan.incertaines == 0
          ? t.bilanRien
          : t.bilanAVerifier,
      textes: [
        if (bilan.nombre > 0) t.bilanCorbeille(tri.media, bilan.nombre),
        if (bilan.nombre > 0) t.copieEnLigne(tri.media),
        if (bilan.incertaines > 0)
          t.bilanIncertaines(tri.media, bilan.incertaines),
        if (bilan.restees > 0) t.bilanRestees(tri.media, bilan.restees),
        if (bilan.dernieres > 0) t.bilanDernieres(tri.media, bilan.dernieres),
        if (bilan.introuvables > 0)
          t.bilanIntrouvables(tri.media, bilan.introuvables),
      ],
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.continuer),
        ),
        if (bilan.nombre > 0)
          TextButton(
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(builder: (_) => EcranCorbeille(tri)),
            ),
            child: Text(t.voirCorbeille(tri.media)),
          ),
        if (bilan.nombre > 0) PropositionVideos(tri),
      ],
    );
  }
}
