import 'package:material_ui/material_ui.dart';

import '../case_photo.dart';
import '../galerie.dart';
import '../langues/textes.dart';
import '../lecteur.dart';
import '../symbole.dart';
import '../tri.dart';
import 'videos.dart';

/// Reprendre une photo regrettée, ou rendre la place pour de bon.
///
/// « Supprimer définitivement » est tout en bas, après toutes les photos :
/// il faut les avoir vues, et le bouton est loin de « Reprendre ».
class EcranCorbeille extends StatefulWidget {
  const EcranCorbeille(this.tri, {super.key});
  final Tri tri;

  @override
  State<EcranCorbeille> createState() => _EcranCorbeilleState();
}

class _EcranCorbeilleState extends State<EcranCorbeille> {
  /// Seules les photos dont l'aperçu a été affiché peuvent être effacées.
  final _affichees = <String>{};

  /// Quand le téléphone effacera chaque photo, s'il le dit.
  var _fins = <String, DateTime>{};

  Tri get tri => widget.tri;
  Textes get t => Textes.de(context);

  @override
  void initState() {
    super.initState();
    tri.galerie.finsDeCorbeille().then((fins) {
      if (mounted) setState(() => _fins = fins);
    });
  }

  String _effacement(List<Photo> contenu) {
    final maintenant = DateTime.now();
    final fins = [
      for (final p in contenu)
        if (_fins[p.id] case final fin? when fin.isAfter(maintenant)) fin,
    ]..sort();
    return fins.length < contenu.length
        ? t.effacement(contenu.length)
        : t.effacement(
            contenu.length,
            premiere: fins.first,
            derniere: fins.last,
          );
  }

  Future<void> _reprendre(BuildContext context, List<Photo> lot) async {
    // Avant l'attente : l'écran peut être fermé ensuite.
    final messages = ScaffoldMessenger.of(context);
    final t = Textes.de(context);
    final n = await tri.restaurer(lot);
    messages.showSnackBar(
      SnackBar(content: Text(n > 0 ? t.deRetour(tri.media, n) : t.rienChange)),
    );
  }

  Future<bool> _confirmerDernieres(BuildContext context, int n) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(t.misesDeCote(tri.media, n)),
          content: Text(t.misesDeCoteTexte(tri.media, n)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(t.supprimerQuandMeme),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(t.laLaisser(n)),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _effacer(BuildContext context, List<Photo> vues) async {
    // Avant l'attente : l'écran peut être fermé ensuite.
    final messages = ScaffoldMessenger.of(context);
    final t = Textes.de(context);
    final videos = AccesVideos.de(context);
    final avant = tri.octetsLiberes;
    var (:nombre, :dernieres) = await tri.effacer(vues);
    if (dernieres.isNotEmpty && context.mounted) {
      if (await _confirmerDernieres(context, dernieres.length)) {
        nombre += (await tri.effacer(dernieres, memeLesDernieres: true)).nombre;
      }
    }
    final gain = tri.octetsLiberes - avant;
    messages.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 8),
        content: Text(
          nombre == 0
              ? t.rienDefinitif
              : [
                  t.libereCetteFois(gain),
                  // La première fois, les deux nombres sont les mêmes.
                  if (videos.octetsLiberes > gain)
                    '${t.libereEnTout(videos.octetsLiberes, ensemble: videos.ensemble)}.',
                ].join('\n'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: tri,
    builder: (context, _) {
      final contenu = tri.corbeille;
      final n = contenu.length;
      final vues = contenu.where((p) => _affichees.contains(p.id)).toList();
      final libre = !tri.occupe;
      return PopScope(
        canPop: libre,
        child: Scaffold(
          appBar: AppBar(),
          body: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                sliver: SliverList.list(
                  children: [
                    Text(
                      t.corbeilleTitre(tri.media, n),
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      n > 0
                          ? t.corbeilleAide(n, _effacement(contenu))
                          : t.corbeilleVide(tri.media),
                    ),
                    if (n == 0 && tri.dejaSupprime) ...[
                      const SizedBox(height: 10),
                      Text(t.copieEnLigne(tri.media)),
                    ],
                    if (n > 1)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: libre
                              ? () => _reprendre(context, contenu)
                              : null,
                          child: Text(t.toutReprendre),
                        ),
                      ),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverGrid.builder(
                  gridDelegate: grillePhotos,
                  itemCount: n,
                  itemBuilder: (context, i) => CasePhoto(
                    galerie: tri.galerie,
                    photo: contenu[i],
                    active: libre,
                    quandAffichee: () {
                      if (_affichees.add(contenu[i].id)) setState(() {});
                    },
                    octets: tri.poidsConnu(contenu[i]),
                    quandOuverte: contenu[i].estVideo
                        ? () => lireVideo(context, tri, contenu[i])
                        : null,
                    icone: const Icone(Dessin.annuler),
                    mot: t.reprendre,
                    action: t.reprendreDu(tri.media, contenu[i].date),
                    quandTouchee: () => _reprendre(context, [contenu[i]]),
                  ),
                ),
              ),
              if (n > 0)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 80, 20, 32),
                  sliver: SliverList.list(
                    children: [
                      Text(
                        t.rendreLaPlace(
                          tri.media,
                          vues.length,
                          tri.poidsDe(vues),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (vues.any(tri.illisible)) ...[
                        RappelIllisibles(tri, vues),
                        const SizedBox(height: 12),
                      ],
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(54),
                          foregroundColor: Theme.of(
                            context,
                          ).colorScheme.onSurface,
                        ),
                        onPressed: libre && vues.isNotEmpty
                            ? () => _effacer(context, vues)
                            : null,
                        child: Text(
                          t.supprimerDefinitivement(tri.media, vues.length),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size.fromHeight(54),
                        ),
                        onPressed: libre
                            ? () => Navigator.of(context).pop()
                            : null,
                        child: Text(t.laisserDansCorbeille),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
