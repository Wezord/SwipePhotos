import 'package:material_ui/material_ui.dart';

import '../galerie.dart';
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
  Widget build(BuildContext context) =>
      tri.media == Media.video || !AccesVideos.de(context).aProposer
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
                const Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Et vos vidéos ? ',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(
                        text:
                            'Une vidéo pèse en général bien plus qu’une photo.',
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () => ouvrirVideos(context),
                  child: const Text('Ajouter mes vidéos'),
                ),
              ],
            ),
          ),
        );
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
  Widget build(BuildContext context) => PageMessage(
    titre: 'Trier aussi vos vidéos ?',
    textes: const [
      'Une vidéo pèse en général bien plus qu’une photo. L’application vous '
          'les montre une par une, les plus lourdes d’abord.',
      'Elles restent sur votre téléphone. Elles ont leur propre liste, et rien '
          'n’est supprimé sans votre accord.',
      'Si vous avez déjà accepté toutes les photos, votre téléphone ne '
          'demandera rien : l’application verra vos vidéos dès que vous '
          'touchez « Ajouter mes vidéos ».',
      'Vous pourrez aussi les ajouter plus tard depuis « Vos photos ».',
    ],
    actions: [
      FilledButton(
        onPressed: videos.ajouter,
        child: const Text('Ajouter mes vidéos'),
      ),
      TextButton(
        onPressed: () {
          videos.pasMaintenant();
          Navigator.of(context).pop();
        },
        child: const Text('Pas maintenant'),
      ),
    ],
  );
}
