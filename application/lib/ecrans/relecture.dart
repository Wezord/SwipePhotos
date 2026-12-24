import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../apparence.dart';
import '../carte.dart';
import '../case_photo.dart';
import '../galerie.dart';
import '../lecteur.dart';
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
      : (widget.tri.liste
          ..sort((a, b) => tri.poidsDe([b]).compareTo(tri.poidsDe([a]))));

  final _defilement = ScrollController();
  bool _toutVu = false;

  /// Seules les photos dont l'aperçu a été affiché peuvent partir.
  final _affichees = <String>{};

  Tri get tri => widget.tri;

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
  /// la copie sauvegardée. https://support.google.com/photos/answer/6128858
  Future<bool> _prevenir() async =>
      tri.dejaSupprime ||
      (await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text('Vos ${tri.media.nom}s sont-elles sauvegardées ?'),
              content: SingleChildScrollView(
                child: Text(
                  'Si Google Photos ou un autre service sauvegarde votre '
                  'galerie, une ${tri.media.nom} supprimée ici peut aussi '
                  'disparaître de votre compte. L’application ne peut pas le '
                  'vérifier. En cas de doute, commencez par une seule '
                  '${tri.media.nom}.',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Annuler'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('J’ai compris, continuer'),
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
        ? 'Rien n’a été supprimé : l’application n’arrive pas à enregistrer. '
              'Libérez un peu de place, puis réessayez.'
        : bilan.erreur
        ? 'La suppression n’a pas marché. Votre liste est intacte.'
        : bilan.restees > 0
        ? 'Rien n’a été supprimé. Votre liste est intacte.'
        : 'Ces ${tri.media.nom}s sont introuvables ou ont changé. Rien n’a été '
              'supprimé.';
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
                        n > 0
                            ? '${tri.media.nombre(n)} à supprimer'
                            : 'Rien à supprimer',
                        style: textes.headlineLarge,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Touchez une ${tri.media.nom} pour '
                        '${tri.media == Media.video ? 'la lire' : 'l’agrandir'}, '
                        'la croix pour la garder.',
                      ),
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
                          ? 'Voir la suite'
                          : tri.occupe
                          ? 'En attente du téléphone…'
                          : n > 0
                          ? 'Supprimer ${tri.media.nombre(n)}, '
                                'environ ${poids(tri.poidsDe(liste))}'
                          : 'Supprimer',
                    ),
                  ),
                  AlertePanne(tri),
                  if (dernieres > 0)
                    Text(
                      dernieres > 1
                          ? 'Attention : $dernieres photos sont peut-être des '
                                'dernières copies. Leurs photos semblables '
                                'sont déjà supprimées.'
                          : 'Attention : une photo est peut-être une dernière '
                                'copie. Ses photos semblables sont déjà '
                                'supprimées.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  if (liste.where(tri.illisible).length case final k when k > 0)
                    Text(
                      '${tri.media.nombre(k)} : lecture impossible ici, vous '
                      'ne ${k > 1 ? 'les' : 'l’'}${k > 1 ? ' ' : ''}avez pas '
                      'vue${k > 1 ? 's' : ''}. Regardez dans votre galerie '
                      'avant de supprimer.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  if (cachees > 0)
                    Text(
                      '${tri.media.nombre(cachees)} pas encore affichées : elles ne '
                      'seront pas supprimées. Remontez pour les voir.',
                      textAlign: TextAlign.center,
                    ),
                  Text(
                    _toutVu
                        ? 'Elles iront dans la corbeille du téléphone. Vous '
                              'pourrez encore les récupérer.'
                        : 'Regardez toute la liste avant de supprimer.',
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
    final date = jour(photo.date);
    return CasePhoto(
      galerie: tri.galerie,
      photo: photo,
      active: !tri.occupe,
      entouree: !supprimer,
      icone: Marque(croix: supprimer),
      action: supprimer
          ? 'Garder la ${tri.media.nom} du $date'
          : 'Supprimer finalement la ${tri.media.nom} du $date',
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
  Widget build(BuildContext context) => PageMessage(
    titre: bilan.nombre > 0
        ? 'Environ ${poids(bilan.octets)} dans la corbeille'
        : bilan.incertaines == 0
        ? 'Rien n’a été supprimé'
        : 'Suppression à vérifier',
    textes: [
      if (bilan.nombre > 0)
        '${tri.media.nombre(bilan.nombre)} que vous pouvez encore récupérer. '
            'La place n’est pas encore libérée : elle le sera quand la '
            'corbeille du téléphone sera vidée.',
      if (bilan.incertaines > 0)
        '${tri.media.nombre(bilan.incertaines)} : le téléphone a accepté, mais '
            'l’application n’a pas pu vérifier. Regardez dans votre '
            'galerie.',
      if (bilan.restees > 0)
        '${tri.media.nombre(bilan.restees)} : pas de suppression. Elles restent '
            'dans votre liste.',
      if (bilan.dernieres > 0)
        '${tri.media.nombre(bilan.dernieres)} : gardée${bilan.dernieres > 1 ? 's' : ''}, '
            'car celle que vous vouliez garder à la place n’est plus dans '
            'votre galerie.',
      if (bilan.introuvables > 0)
        '${tri.media.nombre(bilan.introuvables)} : introuvables ou modifiées, donc '
            'laissées de côté.',
    ],
    actions: [
      FilledButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Continuer'),
      ),
      if (bilan.nombre > 0)
        TextButton(
          onPressed: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(builder: (_) => EcranCorbeille(tri)),
          ),
          child: Text('Voir la corbeille ou reprendre une ${tri.media.nom}'),
        ),
      if (bilan.nombre > 0) PropositionVideos(tri),
    ],
  );
}
