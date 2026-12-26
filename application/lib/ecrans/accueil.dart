import 'package:material_ui/material_ui.dart';

import '../galerie.dart';
import '../langues/textes.dart';
import '../symbole.dart';
import '../tri.dart';
import 'comment_trier.dart';

/// Un message centré et ses boutons, lisible aussi en grand texte.
class PageMessage extends StatelessWidget {
  const PageMessage({
    super.key,
    required this.titre,
    required this.textes,
    this.entete,
    this.actions = const [],
  });

  final Widget? entete;
  final String titre;
  final List<String> textes;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              ?entete,
              Text(titre, style: Theme.of(context).textTheme.headlineLarge),
              for (final t in textes) Text(t),
              ...actions,
            ],
          ),
        ),
      ),
    ),
  );
}

class EcranAccueil extends StatelessWidget {
  const EcranAccueil(this.tri, {super.key});
  final Tri tri;

  @override
  Widget build(BuildContext context) {
    final t = Textes.de(context);
    return PageMessage(
      entete: Align(
        alignment: Alignment.centerLeft,
        child: Symbole(
          taille: 136,
          photo: true,
          couleur: Theme.of(context).colorScheme.onSurface,
          fond: Theme.of(context).colorScheme.surface,
        ),
      ),
      titre: t.accueilTitre,
      textes: t.accueilTextes,
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (context) => EcranEssai(
                terminer: t.commencer,
                quandFini: () {
                  Navigator.of(context).pop();
                  tri.demanderAcces();
                },
              ),
            ),
          ),
          child: Text(t.essayerLeGeste),
        ),
        TextButton(onPressed: tri.demanderAcces, child: Text(t.commencer)),
      ],
    );
  }
}

class EcranRefus extends StatelessWidget {
  const EcranRefus(this.tri, {super.key});
  final Tri tri;

  @override
  Widget build(BuildContext context) {
    final t = Textes.de(context);
    return tri.media == Media.photo
        ? PageMessage(
            titre: t.refusTitre(tri.media),
            textes: t.refusTextes(tri.media),
            actions: [
              FilledButton(
                onPressed: tri.galerie.ouvrirReglages,
                child: Text(t.ouvrirReglages),
              ),
            ],
          )
        : PageMessage(
            titre: t.refusTitre(tri.media),
            textes: t.refusTextes(tri.media),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(t.continuerAvecPhotos),
              ),
              TextButton(
                onPressed: tri.galerie.ouvrirReglages,
                child: Text(t.ouvrirReglages),
              ),
            ],
          );
  }
}

class EcranErreur extends StatelessWidget {
  const EcranErreur(this.tri, {super.key});
  final Tri tri;

  @override
  Widget build(BuildContext context) {
    final t = Textes.de(context);
    return PageMessage(
      titre: t.erreurTitre(tri.media),
      textes: [t.erreurTexte(tri.media)],
      actions: [
        FilledButton(onPressed: tri.demarrer, child: Text(t.reessayer)),
        if (tri.media == Media.video) const RetourAuxPhotos(),
      ],
    );
  }
}

/// Prévient que les choix ne sont plus enregistrés, sinon n'affiche rien.
class AlertePanne extends StatelessWidget {
  const AlertePanne(this.tri, {super.key});
  final Tri tri;

  @override
  Widget build(BuildContext context) {
    final t = Textes.de(context);
    return !tri.memoireEnPanne
        ? const SizedBox.shrink()
        : Semantics(
            liveRegion: true,
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  t.panneMemoire,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextButton(onPressed: tri.reessayer, child: Text(t.reessayer)),
              ],
            ),
          );
  }
}

/// Refuser les vidéos, ou les quitter, ramène toujours au tri des photos.
class RetourAuxPhotos extends StatelessWidget {
  const RetourAuxPhotos({super.key});

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => Navigator.of(context).pop(),
    child: Text(Textes.de(context).revenirAuxPhotos),
  );
}
