import 'package:material_ui/material_ui.dart';

import '../apparence.dart';
import '../case_photo.dart';
import '../galerie.dart';
import '../lecteur.dart';
import '../tri.dart';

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

  Tri get tri => widget.tri;

  Future<void> _reprendre(BuildContext context, List<Photo> lot) async {
    final messages = ScaffoldMessenger.of(context);
    final n = await tri.restaurer(lot);
    messages.showSnackBar(
      SnackBar(
        content: Text(
          n > 0
              ? '${tri.media.nombre(n)} de retour dans votre galerie.'
              : 'Rien n’a changé.',
        ),
      ),
    );
  }

  Future<bool> _confirmerDernieres(BuildContext context, int n) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            n > 1
                ? '$n ${tri.media.noms} mises de côté'
                : 'Une ${tri.media.nom} mise de côté',
          ),
          content: Text(
            'Vous aviez gardé une ${tri.media.nom} semblable, mais elle n’est plus dans '
            'votre galerie. ${n > 1 ? 'Ce sont' : 'C’est'} peut-être '
            '${n > 1 ? 'les dernières copies' : 'la dernière copie'}. '
            'Une suppression définitive ne peut pas être annulée.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Supprimer quand même'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(n > 1 ? 'Les laisser' : 'La laisser'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _effacer(BuildContext context, List<Photo> vues) async {
    final messages = ScaffoldMessenger.of(context);
    final avant = tri.octetsLiberes;
    var (:nombre, :dernieres) = await tri.effacer(vues);
    if (dernieres.isNotEmpty && context.mounted) {
      if (await _confirmerDernieres(context, dernieres.length)) {
        nombre += (await tri.effacer(dernieres, memeLesDernieres: true)).nombre;
      }
    }
    messages.showSnackBar(
      SnackBar(
        content: Text(
          nombre > 0
              ? 'Environ ${poids(tri.octetsLiberes - avant)} libérés.'
              : 'Rien n’a été supprimé définitivement.',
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
                      n > 0
                          ? '${tri.media.nombre(n)} dans la corbeille'
                          : 'Rien dans la corbeille',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      n > 0
                          ? 'Une ${tri.media.nom} vous manque ? Touchez la flèche pour la '
                                'remettre dans votre galerie. Le téléphone '
                                'videra sa corbeille tout seul après un délai.'
                          : 'Cet écran montre les ${tri.media.noms} supprimées avec '
                                'cette application et encore récupérables.',
                    ),
                    if (n > 1)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: libre
                              ? () => _reprendre(context, contenu)
                              : null,
                          child: const Text('Tout reprendre'),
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
                    icone: const Icon(Icons.undo),
                    action:
                        'Reprendre la ${tri.media.nom} du ${jour(contenu[i].date)}',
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
                        'Pour rendre la place tout de suite, environ '
                        '${poids(tri.poidsDe(vues))}. Vous ne pourrez plus '
                        'récupérer ces ${tri.media.noms}.',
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
                          'Supprimer définitivement ${tri.media.nombre(vues.length)}',
                        ),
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
