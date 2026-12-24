import 'package:material_ui/material_ui.dart';

import '../carte.dart';
import '../tri.dart';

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
  Widget build(BuildContext context) => PageMessage(
    entete: const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 40,
      children: [
        SizedBox.square(
          dimension: 110,
          child: CustomPaint(painter: Crayon(croix: true, trace: 1)),
        ),
        SizedBox.square(
          dimension: 110,
          child: CustomPaint(painter: Crayon(croix: false, trace: 1)),
        ),
      ],
    ),
    titre: 'Faites de la place sur votre téléphone',
    textes: const [
      'Triez vos photos d’un geste : à gauche, vous supprimez ; à droite, '
          'vous gardez.',
      'Vos photos restent sur votre téléphone. Elles ne sont envoyées '
          'nulle part.',
    ],
    actions: [
      FilledButton(
        onPressed: tri.demanderAcces,
        child: const Text('Commencer'),
      ),
    ],
  );
}

class EcranRefus extends StatelessWidget {
  const EcranRefus(this.tri, {super.key});
  final Tri tri;

  @override
  Widget build(BuildContext context) => PageMessage(
    titre: 'Aucune photo à trier pour l’instant',
    textes: const [
      'L’application a besoin de voir vos photos pour vous les présenter '
          'une par une. Rien n’est supprimé sans votre accord.',
      'Dans les réglages, touchez « Autorisations », puis « Photos ».',
    ],
    actions: [
      FilledButton(
        onPressed: tri.galerie.ouvrirReglages,
        child: const Text('Ouvrir les réglages'),
      ),
    ],
  );
}

class EcranErreur extends StatelessWidget {
  const EcranErreur(this.tri, {super.key});
  final Tri tri;

  @override
  Widget build(BuildContext context) => PageMessage(
    titre: 'Impossible de lire vos photos',
    textes: const ['Aucune photo n’a été modifiée.'],
    actions: [
      FilledButton(onPressed: tri.demarrer, child: const Text('Réessayer')),
    ],
  );
}

/// Prévient que les choix ne sont plus enregistrés, sinon n'affiche rien.
class AlertePanne extends StatelessWidget {
  const AlertePanne(this.tri, {super.key});
  final Tri tri;

  @override
  Widget build(BuildContext context) => !tri.memoireEnPanne
      ? const SizedBox.shrink()
      : Semantics(
          liveRegion: true,
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Vos derniers choix ne sont pas enregistrés. Le téléphone est '
                'peut-être plein.',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              TextButton(
                onPressed: tri.reessayer,
                child: const Text('Réessayer'),
              ),
            ],
          ),
        );
}
