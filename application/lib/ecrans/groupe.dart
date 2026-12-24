import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../apparence.dart';
import '../carte.dart';
import '../case_photo.dart';
import '../galerie.dart';
import '../image_photo.dart';
import '../langues/textes.dart';

/// Des photos semblables côte à côte. Rien n'est coché d'avance.
class VueGroupe extends StatefulWidget {
  const VueGroupe({
    super.key,
    required this.galerie,
    required this.groupe,
    required this.conseillee,
    required this.quandChoisi,
    required this.quandSepare,
  });

  final Galerie galerie;
  final List<Photo> groupe;
  final Photo? conseillee;

  /// Reçoit les identifiants des photos à garder.
  final ValueChanged<Set<String>> quandChoisi;
  final VoidCallback quandSepare;

  @override
  State<VueGroupe> createState() => _VueGroupeState();
}

class _VueGroupeState extends State<VueGroupe> {
  final _gardees = <String>{};

  /// À l'arrivée d'un groupe, un appui destiné à la photo précédente ne doit
  /// pas décider pour toutes celles-ci.
  static const delai = Duration(seconds: 1);
  bool _pret = false;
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
    final n = _gardees.length;
    final tout = {for (final p in widget.groupe) p.id};
    return Column(
      children: [
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            gridDelegate: grillePhotos,
            itemCount: total,
            itemBuilder: (_, i) => _case(widget.groupe[i], i + 1),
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
                  onPressed: () =>
                      _decider(() => widget.quandChoisi({..._gardees})),
                  child: Text(
                    n == total
                        ? t.garderLes(total)
                        : t.garderEtSupprimer(n, total - n),
                  ),
                )
              : FilledButton(
                  style: boutonCouleur(bleu),
                  onPressed: () => _decider(() => widget.quandChoisi(tout)),
                  child: Text(t.garderLes(total)),
                ),
        ),
      ],
    );
  }

  Widget _case(Photo photo, int numero) {
    final gardee = _gardees.contains(photo.id);
    return DecoratedBox(
      key: ValueKey(photo.id),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: gardee ? bleu : Colors.transparent, width: 3),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            button: true,
            label: t.agrandirNumero(numero),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => agrandir(context, widget.galerie, photo),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: ImagePhoto(widget.galerie, photo, cote: 800),
              ),
            ),
          ),
          if (photo.id == widget.conseillee?.id)
            Positioned(
              left: 4,
              right: 4,
              top: 4,
              child: Align(
                alignment: Alignment.topLeft,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.all(Radius.circular(4)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    child: Text(
                      t.plusNette,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF17181A),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            right: 2,
            bottom: 2,
            child: Semantics(
              toggled: gardee,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF17181A),
                ),
                onPressed: () => setState(
                  () => gardee
                      ? _gardees.remove(photo.id)
                      : _gardees.add(photo.id),
                ),
                icon: Marque(
                  croix: false,
                  couleur: gardee ? bleu : const Color(0xFF8A8F96),
                ),
                label: Text(gardee ? t.gardee : t.garder),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
