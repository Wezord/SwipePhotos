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
            const Divider(height: 48),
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
    final c = tri.comptage(type);
    final etat = tri.etatType(type);
    final minimum = Apprentissage.choixAvant(type);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              majuscule(t.type(type)),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            subtitle: Text(t.signaler),
            value: etat == EtatType.actif || etat == EtatType.enPause,
            // Un oui avant 8 choix n'aurait aucun effet visible.
            onChanged: etat == EtatType.apprend
                ? null
                : (oui) => tri.repondre(type, oui ? Reponse.oui : Reponse.non),
          ),
          Text(c.total == 0 ? t.aucunChoix : t.choixFaits(c)),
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
          }, style: Theme.of(context).textTheme.bodySmall),
          if (c.total > 0)
            TextButton(
              onPressed: () => tri.oublier(type),
              child: Text(t.oublierChoix),
            ),
        ],
      ),
    );
  }
}
