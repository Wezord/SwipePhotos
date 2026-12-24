import 'package:material_ui/material_ui.dart';

import '../galerie.dart';
import '../langues/textes.dart';
import '../tri.dart';
import '../videos.dart';
import 'accueil.dart';
import 'tri.dart';

/// Rend les vidéos accessibles à toutes les pages.
class AccesVideos extends InheritedNotifier<Videos> {
  const AccesVideos(Videos videos, {super.key, required super.child})
    : super(notifier: videos);

  static Videos de(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AccesVideos>()!.notifier!;
}

void ouvrirVideos(BuildContext context, {bool depuisLaListe = false}) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranVideos(depuisLaListe: depuisLaListe),
      ),
    );

/// « Et vos vidéos ? », tant que la personne n'a répondu ni oui ni
/// « Pas maintenant ».
class PropositionVideos extends StatelessWidget {
  const PropositionVideos(this.tri, {super.key});

  /// Le tri affiché : rien à proposer depuis les vidéos elles-mêmes.
  final Tri tri;

  @override
  Widget build(BuildContext context) {
    final t = Textes.de(context);
    return tri.media == Media.video || !AccesVideos.de(context).aProposer
        ? const SizedBox.shrink()
        : DecoratedBox(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 6,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${t.videosQuestion} ',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(text: t.videosPoids),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () => ouvrirVideos(context),
                    child: Text(t.ajouterVideos),
                  ),
                ],
              ),
            ),
          );
  }
}

/// L'écran qui convient à l'état d'un tri, photos ou vidéos.
class EcranSelonEtat extends StatelessWidget {
  const EcranSelonEtat(
    this.tri, {
    super.key,
    required this.accueil,
    this.depuisLaListe = false,
  });

  final Tri tri;
  final Widget accueil;
  final bool depuisLaListe;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: tri,
    builder: (context, _) => switch (tri.etat) {
      Etat.demarrage => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      Etat.accueil => accueil,
      Etat.refus => EcranRefus(tri),
      Etat.erreur => EcranErreur(tri),
      Etat.pret => EcranTri(tri, depuisLaListe: depuisLaListe),
    },
  );
}

/// La question tant que les vidéos ne sont pas ajoutées, puis leur tri.
class EcranVideos extends StatelessWidget {
  const EcranVideos({super.key, this.depuisLaListe = false});
  final bool depuisLaListe;

  @override
  Widget build(BuildContext context) {
    final videos = AccesVideos.de(context);
    return videos.ajoutees
        ? EcranSelonEtat(
            videos.tri,
            accueil: EcranAjout(videos),
            depuisLaListe: depuisLaListe,
          )
        : EcranAjout(videos);
  }
}

class EcranAjout extends StatelessWidget {
  const EcranAjout(this.videos, {super.key});
  final Videos videos;

  @override
  Widget build(BuildContext context) {
    final t = Textes.de(context);
    return PageMessage(
      titre: t.videosTitre,
      textes: t.videosTextes,
      actions: [
        FilledButton(onPressed: videos.ajouter, child: Text(t.ajouterVideos)),
        TextButton(
          onPressed: () {
            videos.pasMaintenant();
            Navigator.of(context).pop();
          },
          child: Text(t.pasMaintenant),
        ),
      ],
    );
  }
}
