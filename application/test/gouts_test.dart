import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:swipe_photos/gouts.dart';

/// Une photo du [sujet], jamais deux fois la même.
Regard regard(int sujet, Random r, {bool visage = false}) {
  final v = [
    for (var i = 0; i < Regard.taille; i++)
      (i == sujet ? 1.0 : 0.0) + (r.nextDouble() - .5) * .2,
  ];
  final longueur = sqrt(v.fold(0.0, (s, x) => s + x * x));
  return Regard(
    Int8List.fromList([for (final x in v) (x / longueur * 127).round()]),
    visage: visage,
  );
}

/// Écarte le sujet 0, garde les sujets 1 à 3.
Gouts appris({int choix = 200, int graine = 1}) {
  final r = Random(graine);
  final g = Gouts();
  for (var i = 0; i < choix; i++) {
    g.noter('$i', regard(i % 4, r), supprimer: i % 4 == 0);
  }
  return g;
}

void main() {
  test('apprend le sujet écarté, et le dit avec de vrais voisins', () {
    final g = appris();
    final r = Random(9);
    final avis = g.avis(regard(0, r))!;
    expect(avis.total, 8);
    expect(avis.ecartees, greaterThanOrEqualTo(Gouts.voisinesEcartees));
    for (var sujet = 1; sujet < 4; sujet++) {
      expect(g.avis(regard(sujet, r)), isNull);
    }
  });

  test('un visage n’est jamais suggéré', () {
    final g = appris();
    expect(g.avis(regard(0, Random(9), visage: true)), isNull);
  });

  test('aucun avis avant d’avoir fait ses preuves', () {
    final r = Random(1);
    final g = Gouts();
    for (var i = 0; i < Gouts.debut; i++) {
      expect(g.prevoir(regard(0, r)), isNull);
      g.noter('$i', regard(i % 4, r), supprimer: i % 4 == 0);
    }
    expect(g.prevoir(regard(0, r)), isNotNull);
    expect(g.seuil, isNull, reason: 'aucune prévision encore vérifiée');
  });

  test('des choix sans logique ne donnent presque jamais de suggestion', () {
    var actifs = 0;
    for (var k = 0; k < 20; k++) {
      final r = Random(k);
      final g = Gouts();
      for (var i = 0; i < 300; i++) {
        g.noter('$i', regard(i % 4, r), supprimer: r.nextDouble() < .35);
      }
      if (g.seuil != null) actifs++;
    }
    expect(actifs, lessThanOrEqualTo(1));
  });

  test('changer d’habitude arrête les suggestions', () {
    final g = appris();
    final r = Random(3);
    for (var i = 0; i < 80; i++) {
      g.noter('apres$i', regard(0, r), supprimer: false);
    }
    expect(g.avis(regard(0, r)), isNull);
  });

  test('annuler et changer corrigent ce qui est appris', () {
    final g = appris(choix: 40);
    expect((g.total, g.ecartees), (40, 10));
    g
      ..annuler('0')
      ..changer('4', supprimer: false)
      ..annuler('inconnue');
    expect((g.total, g.ecartees), (39, 8));
    g.toutOublier();
    expect(
      (g.total, g.seuil, g.prevoir(regard(0, Random(1)))),
      (0, null, null),
    );
  });

  test('les plus anciens choix s’en vont', () {
    final g = appris(choix: Gouts.exemplesMax + 50);
    expect(g.total, Gouts.exemplesMax);
    expect(g.ids.first, '50');
  });

  test('aller-retour : mêmes avis, et rien ne désigne une photo oubliée', () {
    final g = appris()..anonymiser({for (var i = 0; i < 200; i++) '$i'});
    expect(g.ids.where((id) => !id.startsWith('oubliee-')), isEmpty);
    final json = jsonDecode(jsonEncode(g.versJson()));
    final relu = Gouts.depuisJson(json);
    expect(relu.seuil, g.seuil);
    final r = Random(9);
    for (var i = 0; i < 8; i++) {
      final p = regard(i % 4, r);
      expect(relu.avis(p) == null, g.avis(p) == null);
    }
  });

  test('des données abîmées ne donnent jamais de suggestion', () {
    for (final json in [
      null,
      'texte',
      {'exemples': 3},
      {
        'exemples': [
          null,
          {'id': 'a', 'supprimer': true, 'regard': 'abc'},
          {'id': 'b', 'supprimer': 'oui', 'regard': ''},
          {'id': 3},
        ],
      },
    ]) {
      final g = Gouts.depuisJson(json);
      expect((g.total, g.seuil), (0, null));
    }
    expect(Regard.depuisTexte('@@'), isNull);
    expect(Regard.depuisTexte(base64Encode([1, 2])), isNull);
  });

  test('un résumé relu est le même', () {
    final a = regard(2, Random(1), visage: true);
    final b = Regard.depuisTexte(a.texte)!;
    expect(b.vecteur, a.vecteur);
    expect(b.visage, isTrue);
  });
}
