import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../apparence.dart';
import '../apprentissage.dart';
import '../langues/textes.dart';
import '../tri.dart';

/// Ce que l'application a retenu, et de quoi le corriger.
class EcranHabitudes extends StatelessWidget {
  const EcranHabitudes(this.tri, {super.key});
  final Tri tri;

  @override
  Widget build(BuildContext context) {
    final t = Textes.de(context);
    return Scaffold(
      appBar: AppBar(),
      body: ListenableBuilder(
        listenable: tri,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text(t.habitudes, style: Theme.of(context).textTheme.headlineLarge),
            const SizedBox(height: 10),
            Text(t.habitudesAide),
            for (final type in TypePhoto.values) _type(context, type),
            const SizedBox(height: 16),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              shape: const Border(),
              title: Text(t.ceQuiCompte),
              expandedAlignment: Alignment.centerLeft,
              childrenPadding: const EdgeInsets.only(bottom: 12),
              children: [Text(t.ceQuiCompteTexte)],
            ),
            const Divider(height: 32),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: tri.occupe ? null : () => _toutOublier(context),
                child: Text(t.toutOublier),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toutOublier(BuildContext context) async {
    final t = Textes.de(context);
    final oui = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.toutOublierTitre),
        content: Text(t.toutOublierTexte),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(t.annuler),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(t.toutOublier),
          ),
        ],
      ),
    );
    if (oui ?? false) tri.toutOublier();
  }

  Widget _type(BuildContext context, TypePhoto type) {
    final t = Textes.de(context);
    final textes = Theme.of(context).textTheme;
    final c = tri.comptage(type);
    final etat = tri.etatType(type);
    final minimum = Apprentissage.choixAvant(type);
    final signalees = etat == EtatType.actif || etat == EtatType.enPause;
    Widget compte(int n, {required bool ecartees}) => MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$n', style: textes.headlineLarge?.copyWith(fontSize: 44)),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              _Case(ecartee: ecartees, largeur: 11),
              Text(
                ecartees ? t.ecartees(n) : t.gardees(n),
                style: textes.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(majuscule(t.type(type)), style: textes.titleMedium),
          if (c.total > 0)
            Wrap(
              spacing: 28,
              runSpacing: 8,
              children: [
                compte(c.supprimees, ecartees: true),
                compte(c.gardees, ecartees: false),
              ],
            ),
          ExcludeSemantics(
            child: Wrap(
              spacing: 5,
              runSpacing: 5,
              children: _cases(c, minimum),
            ),
          ),
          Text(switch (etat) {
            EtatType.coupe => t.suggestionsCoupees,
            _ when !type.parComptage && tri.imagesIllisibles =>
              t.imagesIllisibles,
            EtatType.apprend when c.total < minimum => t.encoreDesChoix(
              minimum - c.total,
            ),
            EtatType.apprend =>
              type.parComptage ? t.choixVarient : t.pasEncoreSur,
            EtatType.aDemander => t.suggestionsPossibles,
            EtatType.actif => t.suggestionsActives(type),
            EtatType.enPause => t.suggestionsEnPause(type),
          }),
          if (!type.parComptage &&
              etat != EtatType.coupe &&
              tri.imagesIllisibles)
            TextButton(
              onPressed: tri.reessayerImages,
              child: Text(t.reessayer),
            ),
          // Un oui avant assez de choix n'aurait aucun effet visible.
          if (etat != EtatType.apprend)
            TextButton(
              onPressed: () =>
                  tri.repondre(type, signalees ? Reponse.non : Reponse.oui),
              child: Text(signalees ? t.nePlusSignaler : t.signaler),
            ),
          if (c.total > 0)
            TextButton(
              onPressed: () => tri.oublier(type),
              child: Text(t.oublierChoix),
            ),
        ],
      ),
    );
  }

  /// Une case par choix, ou des cases vides s'il n'y en a pas. Au-delà de
  /// [_casesMax], en proportion, sans effacer le plus petit des deux côtés.
  static List<Widget> _cases(Comptage c, int minimum) {
    if (c.total == 0) {
      return [for (var i = 0; i < min(minimum, _casesMax); i++) const _Case()];
    }
    final total = min(c.total, _casesMax);
    final ecartees = c.total <= _casesMax
        ? c.supprimees
        : (c.supprimees / c.total * total).round().clamp(
            c.supprimees > 0 ? 1 : 0,
            total - (c.gardees > 0 ? 1 : 0),
          );
    return [for (var i = 0; i < total; i++) _Case(ecartee: i < ecartees)];
  }

  static const _casesMax = 24;
}

/// Une petite photo : pleine si elle est écartée, entourée si elle est gardée.
class _Case extends StatelessWidget {
  const _Case({this.ecartee, this.largeur = 16});

  /// Nul : pas encore de choix.
  final bool? ecartee;
  final double largeur;

  @override
  Widget build(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    return Container(
      width: largeur,
      height: largeur * 1.3,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(2),
        color: ecartee ?? false ? couleurs.onSurface : null,
        border: switch (ecartee) {
          true => null,
          false => Border.all(color: tourGardee(context), width: largeur * .16),
          null => Border.all(color: couleurs.outlineVariant, width: 1.5),
        },
      ),
    );
  }
}
