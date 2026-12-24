import 'package:material_ui/material_ui.dart';

import '../apparence.dart';
import '../carte.dart';
import '../galerie.dart';
import '../image_photo.dart';
import '../tri.dart';
import 'accueil.dart';

/// Dernier contrôle avant la suppression.
class EcranRelecture extends StatefulWidget {
  const EcranRelecture(this.tri, {super.key});
  final Tri tri;

  @override
  State<EcranRelecture> createState() => _EcranRelectureState();
}

class _EcranRelectureState extends State<EcranRelecture> {
  // Figée à l'ouverture : une photo gardée reste visible, on peut se raviser.
  late final List<Photo> _photos = widget.tri.liste;

  Tri get tri => widget.tri;

  Future<void> _supprimer() async {
    final bilan = await tri.supprimer(_photos);
    if (!mounted) return;
    if (bilan.nombre > 0 || bilan.incertaines > 0) {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => EcranBilan(bilan)),
      );
      return;
    }
    final message = bilan.erreur
        ? 'La suppression n’a pas marché. Votre liste est intacte.'
        : bilan.restees > 0
        ? 'Rien n’a été supprimé. Votre liste est intacte.'
        : 'Ces photos sont introuvables ou ont changé. Rien n’a été '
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
      final liste = _photos.where(tri.aSupprimer).toList();
      final n = liste.length;
      final textes = Theme.of(context).textTheme;
      return PopScope(
        canPop: !tri.occupe,
        child: Scaffold(
          appBar: AppBar(),
          body: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                sliver: SliverList.list(
                  children: [
                    Text(
                      n > 0 ? '${photos(n)} à supprimer' : 'Rien à supprimer',
                      style: textes.headlineLarge,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Touchez une photo pour l’agrandir, la croix pour '
                      'la garder.',
                    ),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 3 / 4,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: _photos.length,
                  itemBuilder: (_, i) => _case(_photos[i]),
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  FilledButton(
                    style: boutonCouleur(rouge),
                    onPressed: n > 0 && !tri.occupe ? _supprimer : null,
                    child: Text(
                      tri.occupe
                          ? 'En attente du téléphone…'
                          : n > 0
                          ? 'Supprimer ${photos(n)}, '
                                'environ ${poids(tri.poidsDe(liste))}'
                          : 'Supprimer',
                    ),
                  ),
                  Text(
                    'Elles iront dans la corbeille du téléphone. Vous '
                    'pourrez encore les récupérer.',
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
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: supprimer ? Colors.transparent : bleu,
          width: 3,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            button: true,
            label: 'Agrandir la photo du $date',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: tri.occupe
                  ? null
                  : () => agrandir(context, tri.galerie, photo),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: ImagePhoto(tri.galerie, photo, cote: 512),
              ),
            ),
          ),
          Positioned(
            right: 2,
            bottom: 2,
            child: IconButton(
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                minimumSize: const Size(48, 48),
              ),
              tooltip: supprimer
                  ? 'Garder la photo du $date'
                  : 'Supprimer finalement la photo du $date',
              onPressed: tri.occupe
                  ? null
                  : () => tri.changer(photo, supprimer: !supprimer),
              icon: Marque(croix: supprimer),
            ),
          ),
        ],
      ),
    );
  }
}

class EcranBilan extends StatelessWidget {
  const EcranBilan(this.bilan, {super.key});
  final Bilan bilan;

  @override
  Widget build(BuildContext context) => PageMessage(
    titre: bilan.nombre > 0
        ? 'Environ ${poids(bilan.octets)} dans la corbeille'
        : 'Suppression à vérifier',
    textes: [
      if (bilan.nombre > 0)
        '${photos(bilan.nombre)} que vous pouvez encore récupérer. '
            'La place n’est pas encore libérée : elle le sera quand la '
            'corbeille du téléphone sera vidée.',
      if (bilan.incertaines > 0)
        '${photos(bilan.incertaines)} : le téléphone a accepté, mais '
            'l’application n’a pas pu vérifier. Regardez dans votre '
            'galerie.',
      if (bilan.restees > 0)
        '${photos(bilan.restees)} : pas de suppression. Elles restent '
            'dans votre liste.',
      if (bilan.introuvables > 0)
        '${photos(bilan.introuvables)} : introuvables ou modifiées, donc '
            'laissées de côté.',
    ],
    actions: [
      FilledButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Continuer'),
      ),
    ],
  );
}
