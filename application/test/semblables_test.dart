import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:swipe_photos/semblables.dart';

import 'codes_test.dart' show capture, hauteur, largeur;

/// Une scène vue avec un zoom, un déplacement et une luminosité.
Signature scene(
  int graine, {
  double zoom = 1,
  double dx = 0,
  double dy = 0,
  double lumiere = 1,
  List<double> teinte = const [1, 1, 1],
}) {
  final h = Random(graine);
  final ondes = [
    for (var i = 0; i < 6; i++)
      (h.nextDouble() * 9, h.nextDouble() * 9, h.nextDouble() * 6),
  ];
  final rgba = Uint8List(160 * 120 * 4);
  for (var i = 0; i < 160 * 120; i++) {
    final x = ((i % 160) / 160 - .5) * zoom + .5 + dx;
    final y = ((i ~/ 160) / 120 - .5) * zoom + .5 + dy;
    var v = 0.0;
    for (final (a, b, c) in ondes) {
      v += sin(a * x + b * y + c);
    }
    for (var k = 0; k < 3; k++) {
      rgba[i * 4 + k] = ((110 + v * 18) * lumiere * teinte[k])
          .clamp(0, 255)
          .round();
    }
    rgba[i * 4 + 3] = 255;
  }
  return Signature.depuisRgba(160, 120, rgba);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('la même scène un peu déplacée, zoomée ou éclaircie', () {
    for (var g = 0; g < 20; g++) {
      final a = scene(g);
      expect(a.ressembleA(scene(g, dx: .06, dy: -.05)), isTrue, reason: '$g');
      expect(a.ressembleA(scene(g, zoom: .87)), isTrue, reason: '$g');
      expect(a.ressembleA(scene(g, lumiere: .8)), isTrue, reason: '$g');
      expect(a.ressembleA(scene(g, teinte: [1.2, 1, .8])), isFalse);
    }
  });

  /// Une photo de la maquette, ou la bande allant de [de] à [a] de sa largeur.
  Future<Signature> photo(String nom, [double de = 0, double a = 1]) async {
    final octets = File('../design/maquette/img/$nom.jpg').readAsBytesSync();
    final image = (await (await ui.instantiateImageCodec(
      octets,
    )).getNextFrame()).image;
    final rgba = (await image.toByteData())!.buffer.asUint8List();
    final debut = (de * image.width).round();
    final l = (a * image.width).round() - debut;
    return Signature.depuisRgba(
      l,
      image.height,
      Uint8List.fromList([
        for (var y = 0; y < image.height; y++)
          ...rgba.sublist(
            (y * image.width + debut) * 4,
            (y * image.width + debut + l) * 4,
          ),
      ]),
    );
  }

  test('la même vue : les séries sont retrouvées, même floues', () async {
    for (final serie in ['s1', 's2']) {
      final s = [for (final x in 'abc'.split('')) await photo('$serie-$x')];
      for (final a in s) {
        for (final b in s) {
          expect(a.memeVue(b), isTrue, reason: serie);
        }
      }
    }
  });

  test(
    'deux paysages, ou deux côtés d’un paysage, ne sont pas groupés',
    () async {
      final noms = [
        'montagne',
        'lac',
        'riviere',
        'barque',
        'couchant',
        'v-neige-2',
      ];
      final entiers = [for (final n in noms) await photo(n)];
      for (var a = 0; a < noms.length; a++) {
        for (var b = 0; b < a; b++) {
          expect(
            entiers[a].memeVue(entiers[b]),
            isFalse,
            reason: '${noms[a]} ${noms[b]}',
          );
        }
        final gauche = await photo(noms[a], 0, .55);
        final droite = await photo(noms[a], .45, 1);
        expect(gauche.memeVue(droite), isFalse, reason: noms[a]);
        expect(gauche.memeVue(gauche), isTrue, reason: noms[a]);
      }
    },
  );

  test('une image très allongée se compare sans erreur', () {
    final bande = Signature.depuisRgba(512, 40, Uint8List(512 * 40 * 4));
    expect(bande.memeVue(bande), isFalse, reason: 'unie');
  });

  test('une image unie ne ressemble à rien', () {
    final noir = Signature.depuisRgba(64, 64, Uint8List(64 * 64 * 4));
    expect(noir.ressembleA(noir), isFalse);
  });

  test('deux captures différentes ne sont pas groupées', () {
    Signature signer(int g) {
      final gris = capture(g);
      final rgba = Uint8List(gris.length * 4);
      for (var i = 0; i < gris.length; i++) {
        rgba.fillRange(i * 4, i * 4 + 4, gris[i]);
      }
      return Signature.depuisRgba(largeur, hauteur, rgba);
    }

    final s = [for (var g = 0; g < 16; g++) signer(g)];
    for (var a = 0; a < s.length; a++) {
      expect(s[a].ressembleA(s[a], strict: true), isTrue);
      for (var b = 0; b < a; b++) {
        expect(s[a].ressembleA(s[b], strict: true), isFalse, reason: '$a $b');
      }
    }
  });

  test('un groupe n’enchaîne pas des photos de plus en plus différentes', () {
    final g = formerGroupe(0.0, [.6, 1.2, .3], (a, b) => (a - b).abs() < 1);
    expect(g, [0, .6, .3]);
  });

  // Porté de ingenieur/simulation/groupes_doublons.py.
  test('20 000 scénarios : aucun groupe vidé sans geste explicite', () {
    final h = Random(0);
    var retenues = 0, videsExplicites = 0;
    for (var essai = 0; essai < 20000; essai++) {
      final n = 2 + h.nextInt(11);
      final place = [for (var i = 0; i < n; i++) h.nextDouble() * 5];
      final galerie = {for (var i = 0; i < n; i++) '$i'};
      final aTrier = {...galerie};
      final gardees = <String>{};
      final liste = <String>{};
      final copies = <String, List<String>>{};
      bool proche(String a, String b) =>
          (place[int.parse(a)] - place[int.parse(b)]).abs() < 1;
      String tirer(Iterable<String> l) => l.elementAt(h.nextInt(l.length));
      for (var geste = 1 + h.nextInt(25); geste > 0; geste--) {
        final a = h.nextDouble();
        if (a < .5 && aTrier.isNotEmpty) {
          final depart = tirer(aTrier);
          final groupe = formerGroupe(
            depart,
            aTrier.where((p) => p != depart),
            proche,
          );
          final garde = {
            for (final p in groupe)
              if (h.nextDouble() < .4) p,
          };
          for (final p in groupe) {
            aTrier.remove(p);
            (garde.contains(p) ? gardees : liste).add(p);
            if (!garde.contains(p) && garde.isNotEmpty) copies[p] = groupe;
          }
        } else if (a < .65 && aTrier.isNotEmpty) {
          final p = tirer(aTrier);
          aTrier.remove(p);
          liste.add(p);
        } else if (a < .8 && liste.isNotEmpty) {
          final p = tirer(liste);
          liste.remove(p);
          copies.remove(p);
          gardees.add(p);
        } else if (a < .95 && galerie.isNotEmpty) {
          galerie.remove(tirer(galerie)); // effacée hors de l'application
        }
      }
      final lot = [
        for (final p in liste)
          if (galerie.contains(p)) p,
      ];
      final r = copiesARetenir(
        lot,
        copies,
        (p) => galerie.contains(p) && !liste.contains(p),
      );
      retenues += r.length;
      final apres = galerie.difference({...lot}.difference(r));
      for (final p in lot) {
        if (r.contains(p)) continue;
        final groupe = copies[p];
        if (groupe == null) {
          videsExplicites++;
          continue;
        }
        expect(groupe.any(apres.contains), isTrue, reason: 'essai $essai');
      }
    }
    expect(retenues, greaterThan(100), reason: 'le cas doit se présenter');
    expect(videsExplicites, greaterThan(100));
  });
}
