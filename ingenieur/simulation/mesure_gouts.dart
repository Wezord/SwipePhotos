/// Que vaut l'apprentissage de l'application (lib/gouts.dart) sur de VRAIES
/// photos publiques, avec des goûts INVENTÉS ? Ne dit pas ce que les gens
/// suppriment vraiment : seul un essai avec des personnes le dira.
///
/// Données : photos.tsv, écrit par projection_images.py.
/// Depuis application/ : dart run ../ingenieur/simulation/mesure_gouts.dart <photos.tsv>
library;

// ignore_for_file: avoid_print, avoid_relative_lib_imports

import 'dart:io';
import 'dart:math';

import '../../application/lib/gouts.dart';

typedef Photo = ({String large, String fin, Regard regard});

const personnes = 120, choix = 800;

double normale(Random r) =>
    sqrt(-2 * log(1 - r.nextDouble())) * cos(2 * pi * r.nextDouble());

void main(List<String> args) {
  final photos = [
    for (final l in File(args.single).readAsLinesSync())
      if (l.split('\t') case [final a, final b, final c])
        (large: a, fin: b, regard: Regard.depuisTexte(c)!),
  ];
  final horloge = Stopwatch()..start();
  // (nom, sujets précis, écart des goûts, part de caprice)
  for (final (nom, precis, ecart, caprice) in const [
    ('goûts nets, par grand sujet', false, 1.6, 0.0),
    ('goûts nets, par sujet précis', true, 1.6, 0.0),
    ('goûts capricieux', false, 1.2, 1.5),
    ('au hasard, sans aucun goût', false, 0.0, 0.0),
  ]) {
    var actifs = 0, vues = 0, tot = 0, justes = 0, tard = 0, base = 0;
    var visagesSuggeres = 0;
    final premieres = <int>[];
    for (var k = 0; k < personnes; k++) {
      final r = Random(k);
      final gouts = <String, double>{};
      final g = Gouts();
      final ordre = [...photos]..shuffle(r);
      int? premiere;
      for (var i = 0; i < choix; i++) {
        final p = ordre[i];
        final z =
            gouts.putIfAbsent(
              precis ? p.fin : p.large,
              () => log(.35 / .65) + ecart * normale(r),
            ) +
            caprice * normale(r);
        final supprimer = r.nextDouble() < 1 / (1 + exp(-z));
        final suggeree = g.avis(p.regard) != null;
        if (supprimer) base++;
        vues++;
        if (suggeree) {
          premiere ??= i;
          i < choix / 2 ? tot++ : tard++;
          if (supprimer) justes++;
          if (p.regard.visage) visagesSuggeres++;
        }
        g.noter('$k-$i', p.regard, supprimer: supprimer, suggere: suggeree);
      }
      if (premiere != null) {
        actifs++;
        premieres.add(premiere);
      }
    }
    premieres.sort();
    final n = tot + tard, moitie = personnes * choix / 2;
    String part(num a, num b) => b == 0 ? '-' : '${(100 * a / b).round()} %';
    print(
      '$nom : écartées ${part(base, vues)} | personnes avec suggestions '
      '${part(actifs, personnes)}, dès ${premieres.isEmpty ? '-' : premieres[premieres.length ~/ 2]} choix '
      '(médiane) | suggérées pour 100 photos '
      '${(100 * tot / moitie).toStringAsFixed(1)} puis '
      '${(100 * tard / moitie).toStringAsFixed(1)} | justes ${part(justes, n)} '
      '($n suggestions, $visagesSuggeres visages)',
    );
  }
  final g = Gouts();
  final duree = Stopwatch()..start();
  for (var i = 0; i < 1000; i++) {
    g.noter('$i', photos[i].regard, supprimer: i % 3 == 0);
  }
  print(
    '1 000 choix : ${duree.elapsedMilliseconds} ms ; total ${horloge.elapsed.inSeconds} s',
  );
}
