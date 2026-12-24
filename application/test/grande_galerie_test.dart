import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:swipe_photos/galerie.dart';
import 'package:swipe_photos/semblables.dart';
import 'package:swipe_photos/tri.dart';

import 'tri_test.dart' show FausseGalerie, FausseMemoire, ids, photo;

/// Compte les lectures de poids simultanées.
class GalerieComptee extends FausseGalerie {
  GalerieComptee(super.contenu);

  var enCours = 0;
  var maximum = 0;
  final pesees = <String>[];
  final illisibles = <String>{};

  @override
  Future<int> poids(Photo photo) async {
    maximum = max(maximum, ++enCours);
    pesees.add(photo.id);
    await Future<void>.delayed(Duration.zero);
    enCours--;
    if (illisibles.contains(photo.id)) throw StateError('poids');
    return 2000000;
  }
}

/// Des images toutes différentes : aucune comparaison ne s'arrête tôt.
class GalerieVariee extends FausseGalerie {
  GalerieVariee(super.contenu);

  @override
  Future<Signature> signature(Photo photo) async {
    final h = Random(int.parse(photo.id));
    return Signature.depuisRgba(
      32,
      32,
      Uint8List.fromList([
        for (var i = 0; i < 32 * 32 * 4; i++) h.nextInt(256),
      ]),
    );
  }
}

void main() {
  test('une rafale de 100 photos ne fige pas l’écran', () async {
    final photos = [
      for (var i = 0; i < 100; i++)
        Photo(
          id: '$i',
          date: DateTime(2026, 1, 28, 12).subtract(Duration(milliseconds: i)),
          largeur: 400,
          hauteur: 300,
        ),
    ];
    final tri = Tri(GalerieVariee(photos), FausseMemoire());
    await tri.demarrer();
    await pumpEventQueue(times: 500);
    final duree = Stopwatch()..start();
    for (var i = 0; i < 12; i++) {
      tri.choisir(tri.courante!, supprimer: false);
      tri.groupe;
    }
    // Moins d'une demi-seconde en temps normal, plus de 9 s si l'on compare
    // toutes les photos du mois entre elles. Marge pour une machine chargée.
    expect(duree.elapsed, lessThan(const Duration(seconds: 4)));
  });

  test(
    'les poids sont lus par petits groupes, une panne n’arrête rien',
    () async {
      final photos = [for (var i = 0; i < 100; i++) photo(i)];
      final galerie = GalerieComptee(photos)..illisibles.add('3');
      final memoire = FausseMemoire()
        ..choix = {for (final p in photos) p.empreinte: true};
      final tri = Tri(galerie, memoire);
      await tri.demarrer();
      await tri.supprimer(const []);
      while (galerie.pesees.length < 100 || galerie.enCours > 0) {
        await Future<void>.delayed(Duration.zero);
      }
      await pumpEventQueue();
      expect(galerie.maximum, inInclusiveRange(2, 16));
      expect(galerie.pesees.toSet(), hasLength(100));
      expect(tri.poidsConnu(photos[3]), isNull);
      expect(tri.poidsDe(tri.liste), 99 * 2000000);
    },
  );

  test(
    'reprendre une partie de la corbeille laisse le reste dans l’ordre',
    () async {
      final photos = [for (var i = 0; i < 30; i++) photo(i)];
      final galerie = FausseGalerie([...photos]);
      final memoire = FausseMemoire()
        ..choix = {for (final p in photos) p.empreinte: true};
      final tri = Tri(galerie, memoire);
      await tri.demarrer();
      await tri.supprimer(tri.liste);
      final avant = ids(tri.corbeille);
      final reprises = [tri.corbeille[4], tri.corbeille[17]];
      expect(await tri.restaurer(reprises), 2);
      expect(ids(tri.corbeille), [
        for (final id in avant)
          if (!ids(reprises).contains(id)) id,
      ]);
      expect(tri.liste, isEmpty);
      expect(reprises.any(tri.aSupprimer), isFalse);
    },
  );
}
