import 'package:material_ui/material_ui.dart';

import '../apparence.dart';
import '../carte.dart';
import '../case_photo.dart';
import '../galerie.dart';
import '../image_photo.dart';
import '../lecteur.dart';
import '../tri.dart';
import 'confidentialite.dart';
import 'corbeille.dart';
import 'habitudes.dart';
import 'relecture.dart';
import 'videos.dart';

/// Où en est la place : à vérifier, dans la corbeille, libérée. Sert aux photos
/// et aux vidéos, chacune avec ses propres chiffres.
class EcranMesPhotos extends StatelessWidget {
  const EcranMesPhotos(this.tri, {super.key});
  final Tri tri;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: ListenableBuilder(
      listenable: tri,
      builder: (context, _) {
        final gardees = tri.media == Media.video ? tri.gardees : <Photo>[];
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              sliver: SliverList.list(children: _lignes(context, gardees)),
            ),
            if (gardees.isNotEmpty) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    'Vidéos gardées',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverGrid.builder(
                  gridDelegate: grillePhotos,
                  itemCount: gardees.length,
                  itemBuilder: (context, i) => _gardee(context, gardees[i]),
                ),
              ),
            ],
          ],
        );
      },
    ),
  );

  Widget _gardee(BuildContext context, Photo video) => CasePhoto(
    key: ValueKey(video.id),
    galerie: tri.galerie,
    photo: video,
    active: !tri.occupe,
    entouree: true,
    octets: tri.poidsConnu(video),
    icone: const Marque(croix: false),
    action: 'Supprimer finalement la vidéo du ${jour(video.date)}',
    quandTouchee: () => tri.changer(video, supprimer: true),
    quandOuverte: () => lireVideo(
      context,
      tri,
      video,
      choisir: (s) => tri.changer(video, supprimer: s),
    ),
  );

  List<Widget> _lignes(BuildContext context, List<Photo> gardees) {
    final liste = tri.liste;
    final corbeille = tri.corbeille;
    final nom = tri.media.nom;
    void ouvrir(Widget ecran) => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => ecran));
    Widget ligne(String titre, String detail, [VoidCallback? action]) =>
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(titre, style: Theme.of(context).textTheme.titleMedium),
          subtitle: Text(detail),
          trailing: action == null ? null : const Icon(Icons.chevron_right),
          onTap: action,
        );
    final reste = tri.restantes;
    // Avec un accès partiel, aucune vidéo n'a peut-être été choisie.
    final vide =
        reste == 0 &&
        liste.isEmpty &&
        tri.media == Media.video &&
        gardees.isEmpty;
    return [
      Text(
        'Vos ${tri.media.noms}',
        style: Theme.of(context).textTheme.headlineLarge,
      ),
      const SizedBox(height: 16),
      ligne(
        'À vérifier',
        liste.isEmpty
            ? 'Aucune $nom dans votre liste'
            : '${tri.media.nombre(liste.length)}, environ '
                  '${poids(tri.poidsDe(liste))}, encore sur votre téléphone',
        liste.isEmpty ? null : () => ouvrir(EcranRelecture(tri)),
      ),
      ligne(
        'Dans la corbeille',
        corbeille.isEmpty
            ? 'Aucune $nom'
            : '${tri.media.nombre(corbeille.length)}, environ '
                  '${poids(tri.poidsDe(corbeille))}. Pour reprendre une $nom '
                  'ou rendre la place',
        () => ouvrir(EcranCorbeille(tri)),
      ),
      ligne(
        'Libéré',
        tri.octetsLiberes == 0
            ? 'Rien pour l’instant'
            : 'Environ ${poids(tri.octetsLiberes)}',
      ),
      const Divider(height: 32),
      if (tri.media == Media.video) ...[
        ligne(
          vide
              ? 'Aucune vidéo à trier'
              : reste == 0
              ? 'Toutes vos vidéos sont triées'
              : 'Continuer le tri',
          reste == 0
              ? 'Aucune vidéo n’attend votre avis'
              : '${tri.media.nombre(reste)} à voir, les plus lourdes d’abord',
          reste == 0 ? null : () => ouvrirVideos(context, depuisLaListe: true),
        ),
        if (reste > 0)
          ExcludeSemantics(
            child: SizedBox(
              height: 72,
              child: Row(
                spacing: 6,
                children: [
                  for (final v in tri.prochaines(4))
                    Expanded(
                      child: ImagePhoto(
                        key: ValueKey(v.id),
                        tri.galerie,
                        v,
                        cote: 256,
                      ),
                    ),
                ],
              ),
            ),
          ),
        if (tri.partiel)
          ligne(
            'Choisir d’autres vidéos',
            'L’application voit seulement les vidéos choisies',
            tri.choisirPhotos,
          ),
      ] else ...[
        _versLesVideos(context, ligne, ouvrir),
        // Les vidéos n'ont pas de suggestions, donc pas d'habitudes.
        ligne(
          'Vos habitudes',
          'Ce que l’application a retenu de vos choix',
          () => ouvrir(EcranHabitudes(tri)),
        ),
        ligne(
          'Confidentialité',
          'Ce que l’application lit et garde',
          () => ouvrir(const EcranConfidentialite()),
        ),
      ],
    ];
  }

  Widget _versLesVideos(
    BuildContext context,
    Widget Function(String, String, [VoidCallback?]) ligne,
    void Function(Widget) ouvrir,
  ) {
    final videos = AccesVideos.de(context);
    final tri = videos.tri;
    if (!videos.ajoutees) {
      return ligne(
        'Ajouter mes vidéos',
        'Souvent plus lourdes que les photos',
        () => ouvrirVideos(context),
      );
    }
    if (tri.etat != Etat.pret) {
      return ligne(
        'Vos vidéos',
        tri.etat == Etat.demarrage ? 'Chargement…' : 'Pas accessibles',
        () => ouvrirVideos(context),
      );
    }
    return ligne(
      'Vos vidéos',
      tri.restantes > 0
          ? '${tri.media.nombre(tri.restantes)} à voir'
          : 'Aucune à voir',
      () => ouvrir(EcranMesPhotos(tri)),
    );
  }
}
