import 'package:material_ui/material_ui.dart';

import '../apparence.dart';
import '../apprentissage.dart';
import '../tri.dart';

/// Ce que l'application a retenu, et de quoi le corriger.
class EcranHabitudes extends StatelessWidget {
  const EcranHabitudes(this.tri, {super.key});
  final Tri tri;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: ListenableBuilder(
      listenable: tri,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Text(
            'Vos habitudes',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 10),
          const Text(
            'L’application compte vos choix par type de photo, sur ce '
            'téléphone seulement. Elle ne reconnaît que les captures '
            'd’écran pour l’instant. Écarter une photo, c’est la mettre dans '
            'la liste à supprimer. Les choix faits dans un groupe de photos '
            'semblables ne comptent pas.',
          ),
          for (final type in TypePhoto.values)
            if (type.suggerable) _type(context, type),
          const Divider(height: 48),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: tri.occupe ? null : () => _toutOublier(context),
              child: const Text('Tout oublier'),
            ),
          ),
        ],
      ),
    ),
  );

  Future<void> _toutOublier(BuildContext context) async {
    final oui = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tout oublier ?'),
        content: const Text(
          'L’application efface ce qu’elle a appris et repart de zéro. Aucune '
          'photo n’est supprimée. Votre liste à vérifier et la corbeille ne '
          'changent pas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Tout oublier'),
          ),
        ],
      ),
    );
    if (oui ?? false) tri.toutOublier();
  }

  Widget _type(BuildContext context, TypePhoto type) {
    final c = tri.comptage(type);
    final etat = tri.etatType(type);
    final nom = nomType(type);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              nom[0].toUpperCase() + nom.substring(1),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            subtitle: const Text('Me signaler celles à supprimer'),
            value: etat == EtatType.actif || etat == EtatType.enPause,
            // Un oui avant 8 choix n'aurait aucun effet visible.
            onChanged: etat == EtatType.apprend
                ? null
                : (oui) => tri.repondre(type, oui ? Reponse.oui : Reponse.non),
          ),
          Text(
            c.total == 0
                ? 'Aucun choix pour l’instant.'
                : 'Écartées : ${c.supprimees}. Gardées : ${c.gardees}.',
          ),
          Text(switch (etat) {
            EtatType.apprend when c.total < Apprentissage.choixMinimum =>
              'Encore ${Apprentissage.choixMinimum - c.total} choix avant '
                  'de pouvoir vous les signaler.',
            EtatType.apprend => 'Vos choix varient, donc pas de suggestion.',
            EtatType.aDemander => 'Suggestions possibles, si vous voulez.',
            EtatType.actif =>
              'Suggestions actives, sauf pour les favoris, les captures de '
                  'moins de 30 jours et celles avec un code QR ou un '
                  'code-barres, comme un billet.',
            EtatType.enPause =>
              'Vous en gardez de plus en plus : '
                  'suggestions en pause.',
            EtatType.coupe => 'Vous avez coupé ces suggestions.',
          }, style: Theme.of(context).textTheme.bodySmall),
          if (c.total > 0)
            TextButton(
              onPressed: () => tri.oublier(type),
              child: const Text('Oublier ces choix'),
            ),
        ],
      ),
    );
  }
}
