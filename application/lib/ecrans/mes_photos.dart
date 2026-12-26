import 'package:material_ui/material_ui.dart';

import '../apparence.dart';
import '../case_photo.dart';
import '../galerie.dart';
import '../image_photo.dart';
import '../langue.dart';
import '../langues/textes.dart';
import '../lecteur.dart';
import '../symbole.dart';
import '../tri.dart';
import 'comment_trier.dart';
import 'confidentialite.dart';
import 'corbeille.dart';
import 'habitudes.dart';
import 'langue.dart';
import 'licences.dart';
import 'ranger.dart';
import 'relecture.dart';
import 'suggestions.dart';
import 'videos.dart';

/// Où en est la place : à vérifier, dans la corbeille, libérée. Sert aux photos
/// et aux vidéos, chacune avec ses propres chiffres ; seul le total libéré est
/// commun.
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
                    Textes.de(context).videosGardees,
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
    icone: const Marque(supprimer: false, couleur: bleu, fond: Colors.white),
    action: Textes.de(context).supprimerDu(Media.video, video.date),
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
    final t = Textes.de(context);
    void ouvrir(Widget ecran) => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => ecran));
    Widget ligne(
      String titre,
      String detail, [
      VoidCallback? action,
      Widget? icone,
    ]) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: icone,
      title: Text(titre, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Text(detail),
      trailing: action == null ? null : const Icone(Dessin.suite),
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
      Text(t.vos(tri.media), style: Theme.of(context).textTheme.headlineLarge),
      const SizedBox(height: 16),
      if (liste.isNotEmpty) _ecartees(liste),
      ligne(
        t.aVerifier,
        liste.isEmpty
            ? t.listeVide(tri.media)
            : t.listeAVerifier(tri.media, liste.length, tri.poidsDe(liste)),
        liste.isEmpty ? null : () => ouvrir(EcranRelecture(tri)),
      ),
      ligne(
        t.dansLaCorbeille,
        corbeille.isEmpty
            ? t.corbeilleSansRien(tri.media)
            : t.corbeilleContenu(
                tri.media,
                corbeille.length,
                tri.poidsDe(corbeille),
              ),
        () => ouvrir(EcranCorbeille(tri)),
      ),
      if (AccesVideos.de(context) case final v when v.octetsLiberes > 0)
        ligne(
          t.placeLiberee,
          t.libereEnTout(v.octetsLiberes, ensemble: v.ensemble),
        ),
      const Divider(height: 32),
      if (tri.media == Media.video) ...[
        ligne(
          vide
              ? t.aucuneVideoATrier
              : reste == 0
              ? t.videosTriees
              : t.continuerTri,
          reste == 0 ? t.aucuneVideoEnAttente : t.videosAVoir(reste),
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
            t.choisirAutres(tri.media),
            t.videosChoisies,
            tri.choisirPhotos,
          ),
      ] else ...[
        ligne(
          t.ranger,
          t.rangerDetail,
          () => ouvrir(EcranDossiers(tri)),
          const Icone(Dessin.dossier),
        ),
        _versLesVideos(context, ligne, ouvrir),
        if (tri.suggestionsActives)
          ligne(
            t.suggestions,
            t.suggestionsDetail,
            () => ouvrir(EcranSuggestions(tri)),
          ),
        // Les vidéos n'ont pas de suggestions, donc pas d'habitudes.
        ligne(
          t.habitudes,
          t.habitudesDetail,
          () => ouvrir(EcranHabitudes(tri)),
        ),
        ligne(
          t.commentTrier,
          t.commentTrierDetail,
          () => ouvrir(EcranCommentTrier(tri)),
        ),
        // Une icône : à retrouver même sans comprendre la langue affichée.
        ligne(
          t.langue,
          AccesLangue.de(context).code == null
              ? '${t.langueDuTelephone} (${t.nom})'
              : t.nom,
          () => ouvrir(const EcranLangue()),
          const Icon(Icons.language),
        ),
        ligne(
          t.confidentialite,
          t.confidentialiteDetail,
          () => ouvrir(const EcranConfidentialite()),
        ),
        ligne(
          t.licences,
          t.licencesDetail,
          () => ouvrir(const EcranLicences()),
        ),
      ],
    ];
  }

  /// Des photos écartées, pour reconnaître sa liste d'un coup d'œil.
  Widget _ecartees(List<Photo> liste) => ExcludeSemantics(
    child: SizedBox(
      height: 84,
      child: Row(
        spacing: 8,
        children: [
          for (final p in liste.take(4))
            Flexible(
              child: AspectRatio(
                key: ValueKey(p.id),
                aspectRatio: p.proportions,
                child: ImagePhoto(tri.galerie, p, cote: 256),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _versLesVideos(
    BuildContext context,
    Widget Function(String, String, [VoidCallback?]) ligne,
    void Function(Widget) ouvrir,
  ) {
    final t = Textes.de(context);
    final videos = AccesVideos.de(context);
    final tri = videos.tri;
    if (!videos.ajoutees) {
      return ligne(
        t.ajouterVideos,
        t.videosPlusLourdes,
        () => ouvrirVideos(context),
      );
    }
    if (tri.etat != Etat.pret) {
      return ligne(
        t.vos(Media.video),
        tri.etat == Etat.demarrage ? t.chargement : t.pasAccessibles,
        () => ouvrirVideos(context),
      );
    }
    return ligne(
      t.vos(Media.video),
      t.videosRestantes(tri.restantes),
      () => ouvrir(EcranMesPhotos(tri)),
    );
  }
}
