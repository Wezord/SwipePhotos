import 'package:material_ui/material_ui.dart';

import '../apparence.dart';
import '../tri.dart';
import 'corbeille.dart';
import 'habitudes.dart';
import 'relecture.dart';

/// Où en est la place : à vérifier, dans la corbeille, libérée.
class EcranMesPhotos extends StatelessWidget {
  const EcranMesPhotos(this.tri, {super.key});
  final Tri tri;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: ListenableBuilder(
      listenable: tri,
      builder: (context, _) {
        final liste = tri.liste;
        final corbeille = tri.corbeille;
        void ouvrir(Widget ecran) => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => ecran));
        Widget ligne(String titre, String detail, [VoidCallback? action]) =>
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                titre,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              subtitle: Text(detail),
              trailing: action == null ? null : const Icon(Icons.chevron_right),
              onTap: action,
            );
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text(
              'Vos photos',
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            const SizedBox(height: 16),
            ligne(
              'À vérifier',
              liste.isEmpty
                  ? 'Aucune photo dans votre liste'
                  : '${photos(liste.length)}, environ '
                        '${poids(tri.poidsDe(liste))}, encore sur votre '
                        'téléphone',
              liste.isEmpty ? null : () => ouvrir(EcranRelecture(tri)),
            ),
            ligne(
              'Dans la corbeille',
              corbeille.isEmpty
                  ? 'Aucune photo'
                  : '${photos(corbeille.length)}, environ '
                        '${poids(tri.poidsDe(corbeille))}. Pour reprendre une '
                        'photo ou rendre la place',
              () => ouvrir(EcranCorbeille(tri)),
            ),
            ligne(
              'Libéré',
              tri.octetsLiberes == 0
                  ? 'Rien pour l’instant'
                  : 'Environ ${poids(tri.octetsLiberes)}',
            ),
            const Divider(height: 32),
            ligne(
              'Vos habitudes',
              'Ce que l’application a retenu de vos choix',
              () => ouvrir(EcranHabitudes(tri)),
            ),
          ],
        );
      },
    ),
  );
}
