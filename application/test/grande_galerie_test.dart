import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:swipe_photos/galerie.dart';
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

void main() {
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
