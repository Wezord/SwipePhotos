import 'package:material_ui/material_ui.dart';

import '../apparence.dart';
import '../langues/textes.dart';
import '../symbole.dart';
import '../tri.dart';

void ouvrirPeriode(BuildContext context, Tri tri) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => EcranPeriode(tri)));

/// Ne trier qu'une année ou un mois. Seules les périodes où il reste des photos
/// à trier sont proposées.
class EcranPeriode extends StatefulWidget {
  const EcranPeriode(this.tri, {super.key});
  final Tri tri;

  @override
  State<EcranPeriode> createState() => _EcranPeriodeState();
}

class _EcranPeriodeState extends State<EcranPeriode> {
  Tri get tri => widget.tri;

  /// L'année dont les mois sont affichés.
  late int? _ouverte = tri.periode?.annee;

  void _choisir(Periode? periode) {
    Navigator.of(context).pop();
    tri.choisirPeriode(periode);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: tri,
    builder: (context, _) {
      final t = Textes.de(context);
      final textes = Theme.of(context).textTheme;
      final annees = tri.aTrierParMois;
      int total(int annee) => annees[annee]!.values.fold(0, (a, b) => a + b);

      Widget ligne(
        String titre,
        int nombre, {
        required VoidCallback action,
        bool choisie = false,
        bool retrait = false,
        Widget? fin,
      }) => ListTile(
        contentPadding: EdgeInsets.only(left: retrait ? 20 : 0),
        selected: choisie,
        selectedColor: Theme.of(context).colorScheme.onSurface,
        title: Text(titre, style: retrait ? null : textes.titleMedium),
        subtitle: Text(t.resteATrier(nombre)),
        trailing: choisie
            ? Marque(
                supprimer: false,
                couleur: Theme.of(context).colorScheme.primary,
                fond: Theme.of(context).colorScheme.surface,
              )
            : fin,
        onTap: action,
      );

      return Scaffold(
        appBar: AppBar(),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text(t.periodeTitre, style: textes.headlineLarge),
            const SizedBox(height: 10),
            Text(t.periodeAide),
            const SizedBox(height: 10),
            ligne(
              t.touteLaGalerie,
              annees.keys.fold(0, (somme, a) => somme + total(a)),
              choisie: tri.periode == null,
              action: () => _choisir(null),
            ),
            const Divider(),
            for (final MapEntry(key: annee, value: mois) in annees.entries) ...[
              Semantics(
                expanded: annee == _ouverte,
                child: ligne(
                  '$annee',
                  total(annee),
                  fin: RotatedBox(
                    quarterTurns: annee == _ouverte ? 3 : 1,
                    child: const Icone(Dessin.suite),
                  ),
                  action: () => setState(
                    () => _ouverte = annee == _ouverte ? null : annee,
                  ),
                ),
              ),
              if (annee == _ouverte) ...[
                ligne(
                  t.touteLAnnee(annee),
                  total(annee),
                  retrait: true,
                  choisie: tri.periode == (annee: annee, mois: null),
                  action: () => _choisir((annee: annee, mois: null)),
                ),
                for (final MapEntry(key: m, value: nombre) in mois.entries)
                  ligne(
                    majuscule(t.nomPeriode((annee: annee, mois: m))),
                    nombre,
                    retrait: true,
                    choisie: tri.periode == (annee: annee, mois: m),
                    action: () => _choisir((annee: annee, mois: m)),
                  ),
              ],
            ],
          ],
        ),
      );
    },
  );
}
