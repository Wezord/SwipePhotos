import 'package:material_ui/material_ui.dart';

import '../apparence.dart';
import '../carte.dart';
import '../case_photo.dart';
import '../galerie.dart';
import '../gouts.dart';
import '../langues/textes.dart';
import '../tri.dart';
import 'relecture.dart';

/// Les suggestions de toute la galerie, réunies. Rien n'est choisi d'avance :
/// chaque photo mise dans la liste l'est par un geste, puis revue dans la
/// relecture comme les autres.
class EcranSuggestions extends StatefulWidget {
  const EcranSuggestions(this.tri, {super.key});
  final Tri tri;

  @override
  State<EcranSuggestions> createState() => _EcranSuggestionsState();
}

class _EcranSuggestionsState extends State<EcranSuggestions> {
  /// Dans l'ordre où elles sont trouvées. Une photo montrée garde sa place :
  /// la grille ne bouge pas sous le doigt.
  final _montrees = <String, (Photo, Raison)>{};

  Tri get tri => widget.tri;

  @override
  void initState() {
    super.initState();
    tri.chercherPartout(true);
  }

  @override
  void dispose() {
    tri.chercherPartout(false);
    super.dispose();
  }

  void _toucher(Photo photo) => tri.aSupprimer(photo)
      ? tri.sortirDeLaListe(photo)
      : tri.mettreDansLaListe(photo);

  void _verifier() => Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(builder: (_) => EcranRelecture(tri)),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: tri,
    builder: (context, _) {
      final t = Textes.de(context);
      final textes = Theme.of(context).textTheme;
      for (final e in tri.suggestionsTrouvees.entries) {
        _montrees.putIfAbsent(e.key.id, () => (e.key, e.value));
      }
      final montrees = [..._montrees.values];
      final liste = tri.liste;
      final (:vues, :total) = tri.recherche;
      final encore = vues < total;
      return Scaffold(
        appBar: AppBar(),
        body: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              sliver: SliverList.list(
                children: [
                  Text(t.suggestions, style: textes.headlineLarge),
                  const SizedBox(height: 10),
                  Text(t.suggestionsAide),
                  const SizedBox(height: 10),
                  Text(
                    t.suggestionsNombre(montrees.length, encore: encore),
                    style: textes.titleMedium,
                  ),
                  if (encore)
                    Text(
                      t.rechercheEnCours(vues, total),
                      style: textes.bodySmall,
                    ),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  // Plus haute que les autres grilles, pour la raison.
                  childAspectRatio: 1 / 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 8,
                ),
                itemCount: montrees.length,
                itemBuilder: (context, i) {
                  final (photo, raison) = montrees[i];
                  final choisie = tri.aSupprimer(photo);
                  return Column(
                    key: ValueKey(photo.id),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Expanded(
                        child: CasePhoto(
                          galerie: tri.galerie,
                          photo: photo,
                          entouree: choisie,
                          active: !tri.occupe,
                          icone: choisie
                              ? const Icon(Icons.undo)
                              : const Marque(croix: true, couleur: rouge),
                          action: choisie
                              ? t.sortirDeLaListeDu(photo.date)
                              : t.mettreDansLaListeDu(photo.date),
                          quandTouchee: () => _toucher(photo),
                        ),
                      ),
                      Text(
                        t.raison(photo.type, raison),
                        maxLines: 5,
                        overflow: TextOverflow.ellipsis,
                        style: textes.bodySmall,
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
        bottomNavigationBar: liste.isEmpty
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          t.listeEnCours(
                            tri.media,
                            liste.length,
                            tri.poidsDe(liste),
                          ),
                        ),
                      ),
                      TextButton(onPressed: _verifier, child: Text(t.verifier)),
                    ],
                  ),
                ),
              ),
      );
    },
  );
}
