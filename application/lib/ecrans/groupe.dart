import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../apparence.dart';
import '../carte.dart';
import '../case_photo.dart';
import '../galerie.dart';
import '../image_photo.dart';
import '../langues/textes.dart';
import '../semblables.dart';
import '../symbole.dart';

/// Les photos à garder. Dans [choix], vrai veut dire à supprimer. Sans aucun
/// choix, rien n'est encore gardé.
///
/// [seulement] : la personne n'a fait que désigner celles qu'elle garde, donc
/// les autres partent. Sinon, une photo sans choix est gardée.
Set<String> gardeesDuGroupe(
  List<Photo> groupe,
  Map<String, bool> choix, {
  required bool seulement,
}) => {
  if (choix.isNotEmpty)
    for (final p in groupe)
      if (!(choix[p.id] ?? seulement)) p.id,
};

/// Des photos semblables côte à côte. Rien n'est coché d'avance. Chacune se
/// glisse comme dans le tri ; la toucher la garde.
class VueGroupe extends StatefulWidget {
  const VueGroupe({
    super.key,
    required this.galerie,
    required this.groupe,
    required this.avis,
    required this.quandChoisi,
    required this.quandSepare,
    required this.choix,
    required this.seulement,
    required this.quandGlissee,
    required this.quandMarquee,
  });

  final Galerie galerie;
  final List<Photo> groupe;
  final Avis? avis;

  /// Reçoit les identifiants des photos à garder.
  final ValueChanged<Set<String>> quandChoisi;
  final VoidCallback quandSepare;

  /// Vrai : à supprimer. Absente : pas encore choisie.
  final Map<String, bool> choix;

  /// Voir [gardeesDuGroupe].
  final bool seulement;
  final void Function(Photo photo, {required bool supprimer}) quandGlissee;

  /// Faux : touchée pour la garder. Nul : touchée encore, sans choix.
  final void Function(Photo photo, bool? supprimer) quandMarquee;

  @override
  State<VueGroupe> createState() => _VueGroupeState();
}

class _VueGroupeState extends State<VueGroupe> {
  /// À l'arrivée d'un groupe, un appui destiné à la photo précédente ne doit
  /// pas décider pour toutes celles-ci.
  static const delai = Duration(seconds: 1);
  bool _pret = false;
  final _doigts = Doigts();
  Textes get t => Textes.de(context);
  late final Timer _arrivee = Timer(delai, () => _pret = true);

  @override
  void initState() {
    super.initState();
    _arrivee;
  }

  @override
  void dispose() {
    _arrivee.cancel();
    super.dispose();
  }

  void _decider(VoidCallback action) {
    if (_pret) action();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.groupe.length;
    final gardees = gardeesDuGroupe(
      widget.groupe,
      widget.choix,
      seulement: widget.seulement,
    );
    final n = gardees.length;
    final tout = {for (final p in widget.groupe) p.id};
    return Column(
      children: [
        Expanded(
          child: CompteDoigts(
            _doigts,
            child: CustomScrollView(
              slivers: [
                // Un conseil seulement : rien n'est choisi à la place de la
                // personne.
                if (widget.avis case final avis?)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        t.avisGroupe(avis),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 8,
                  ),
                  sliver: SliverGrid.builder(
                    gridDelegate: grillePhotos,
                    itemCount: total,
                    itemBuilder: (_, i) => _case(
                      widget.groupe[i],
                      i + 1,
                      // Dès qu'une est gardée, on voit ce qui va partir.
                      partira: n > 0 && !gardees.contains(widget.groupe[i].id),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextButton(
              onPressed: () => _decider(widget.quandSepare),
              child: Text(t.uneParUne),
            ),
            // Loin de la place du bouton « Supprimer » d'une photo seule.
            if (n == 0)
              TextButton(
                onPressed: () => _decider(() => widget.quandChoisi(const {})),
                child: Text(
                  t.supprimerLes(total),
                  style: const TextStyle(color: rouge),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: n > 0
              ? FilledButton(
                  onPressed: () => _decider(() => widget.quandChoisi(gardees)),
                  child: Text(
                    n == total
                        ? t.garderLes(total)
                        : t.garderEtSupprimer(n, total - n),
                  ),
                )
              : FilledButton(
                  onPressed: () => _decider(() => widget.quandChoisi(tout)),
                  child: Text(t.garderLes(total)),
                ),
        ),
      ],
    );
  }

  Widget _case(Photo photo, int numero, {required bool partira}) {
    final choix = widget.choix[photo.id];
    final gardee = choix == false, supprimee = choix == true;
    final avis = widget.avis;
    final remarques = avis?.remarques[numero - 1] ?? const {};
    final etiquette =
        avis == null || avis.meilleure != numero - 1 && remarques.isEmpty
        ? null
        : t.avisPhoto(remarques, meilleure: avis.meilleure == numero - 1);
    final signe = supprimee || partira
        ? true
        : gardee
        ? false
        : null;
    // Toute la case se glisse, bouton compris.
    return Glissable(
      key: ValueKey(photo.id),
      doigts: _doigts,
      quandChoisi: (_, {required supprimer}) =>
          widget.quandGlissee(photo, supprimer: supprimer),
      builder: (context, position) => DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(2),
          border: Border.all(
            color: gardee ? tourGardee(context) : Colors.transparent,
            width: 3,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Semantics(
              button: true,
              label: t.vignette(numero, supprimer: signe),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => widget.quandMarquee(photo, gardee ? null : false),
                child: Transform.translate(
                  offset: position,
                  child: Transform.rotate(
                    angle: angleDuGeste(position.dx),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ImagePhoto(widget.galerie, photo, cote: 800),
                          ?marqueDuGeste(position.dx, taille: 56) ??
                              switch (signe) {
                                null => null,
                                final s => Verdict(supprimer: s, taille: 56),
                              },
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (etiquette != null)
              Positioned(
                left: 4,
                right: 4,
                top: 4,
                // Le geste peut aussi commencer sur l'étiquette.
                child: IgnorePointer(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.all(Radius.circular(2)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        child: Text(
                          etiquette,
                          style: const TextStyle(
                            fontSize: 14,
                            color: encreClaire,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              right: 0,
              bottom: 0,
              child: IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: encreClaire,
                  minimumSize: const Size(48, 48),
                ),
                tooltip: t.agrandirNumero(numero),
                onPressed: () => agrandir(context, widget.galerie, photo),
                icon: const Icone(Dessin.agrandir, taille: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tout le groupe en petit, sous la photo seule. Toucher une vignette y va.
class BandeGroupe extends StatelessWidget {
  const BandeGroupe({
    super.key,
    required this.galerie,
    required this.groupe,
    required this.actuelle,
    required this.choix,
    required this.quandTouchee,
  });

  final Galerie galerie;
  final List<Photo> groupe;
  final Photo actuelle;
  final Map<String, bool> choix;
  final ValueChanged<Photo> quandTouchee;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 56,
    child: Center(
      child: ListView(
        scrollDirection: Axis.horizontal,
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          for (final (i, p) in groupe.indexed) _vignette(context, p, i),
        ],
      ),
    ),
  );

  Widget _vignette(BuildContext context, Photo p, int i) {
    final supprimer = choix[p.id];
    return Semantics(
      button: true,
      selected: p.id == actuelle.id,
      label: Textes.de(context).vignette(i + 1, supprimer: supprimer),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => quandTouchee(p),
        child: Container(
          width: 50,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              width: 2,
              color: p.id == actuelle.id
                  ? Theme.of(context).colorScheme.onSurface
                  : Colors.transparent,
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ImagePhoto(galerie, p, cote: 256),
              if (supprimer != null) Verdict(supprimer: supprimer, taille: 26),
            ],
          ),
        ),
      ),
    );
  }
}
