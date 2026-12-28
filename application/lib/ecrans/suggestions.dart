import 'package:material_ui/material_ui.dart';

import '../apparence.dart';
import '../apprentissage.dart';
import '../galerie.dart';
import '../gouts.dart';
import '../image_photo.dart';
import '../langues/textes.dart';
import '../symbole.dart';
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
                  if (tri.periode case final p?)
                    Text(t.suggestionsPeriode(t.nomPeriode(p))),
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
            for (final type in TypePhoto.values)
              ..._groupe(context, type, [
                for (final m in montrees)
                  if (m.$1.type == type) m,
              ]),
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

  /// Une sorte de photos. Pour les captures, la raison est la même pour toutes :
  /// elle n'est écrite qu'une fois, sous le titre.
  List<Widget> _groupe(
    BuildContext context,
    TypePhoto type,
    List<(Photo, Raison)> montrees,
  ) {
    if (montrees.isEmpty) return const [];
    final t = Textes.de(context);
    final textes = Theme.of(context).textTheme;
    final commune = type.parComptage;
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
        sliver: SliverList.list(
          children: [
            Text(majuscule(t.type(type)), style: textes.titleMedium),
            if (commune)
              Text(t.raison(type, montrees.first.$2), style: textes.bodySmall),
          ],
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        sliver: SliverLayoutBuilder(
          builder: (context, place) => SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 8,
              // Le bouton et la raison grandissent avec le texte.
              mainAxisExtent:
                  (place.crossAxisExtent - 8) / 2 * 1.1 +
                  MediaQuery.textScalerOf(context).scale(commune ? 48 : 124),
            ),
            itemCount: montrees.length,
            itemBuilder: (context, i) =>
                _case(context, montrees[i].$1, commune ? null : montrees[i].$2),
          ),
        ),
      ),
    ];
  }

  Widget _case(BuildContext context, Photo photo, Raison? raison) {
    final t = Textes.de(context);
    final choisie = tri.aSupprimer(photo);
    return Column(
      key: ValueKey(photo.id),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Semantics(
            button: true,
            label: t.agrandirDu(photo.date),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => agrandir(context, tri.galerie, photo),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Une photo en largeur garde son fond, sans vide autour.
                  ColoredBox(
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                  ),
                  ImagePhoto(tri.galerie, photo, cote: 512),
                  if (choisie) const Verdict(supprimer: true, taille: 56),
                ],
              ),
            ),
          ),
        ),
        Semantics(
          label: choisie
              ? t.sortirDeLaListeDu(photo.date)
              : t.mettreDansLaListeDu(photo.date),
          button: true,
          excludeSemantics: true,
          onTap: tri.occupe ? null : () => _toucher(photo),
          child: TextButton.icon(
            onPressed: tri.occupe ? null : () => _toucher(photo),
            icon: choisie
                ? const Icone(Dessin.annuler)
                : Marque(
                    supprimer: true,
                    couleur: Theme.of(context).colorScheme.onSurface,
                    fond: Theme.of(context).colorScheme.surface,
                  ),
            label: Text(choisie ? t.ecartee : t.ecarter),
          ),
        ),
        if (raison != null)
          Text(
            t.raison(photo.type, raison),
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
      ],
    );
  }
}
