import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:swipe_photos/gouts.dart';
import 'package:swipe_photos/vision.dart';

/// Les vrais modèles, sur les photos de la maquette.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<(int, int, Uint8List)> pixels(String nom) async {
    final octets = File('../design/maquette/img/$nom.jpg').readAsBytesSync();
    final codec = await ui.instantiateImageCodec(octets);
    final image = (await codec.getNextFrame()).image;
    final rgba = await image.toByteData();
    return (image.width, image.height, rgba!.buffer.asUint8List());
  }

  double proximite(Regard a, Regard b) {
    var ab = 0, aa = 0, bb = 0;
    for (var i = 0; i < Regard.taille; i++) {
      ab += a.vecteur[i] * b.vecteur[i];
      aa += a.vecteur[i] * a.vecteur[i];
      bb += b.vecteur[i] * b.vecteur[i];
    }
    return ab / sqrt(aa * bb);
  }

  test('les sujets semblables sont proches, et un visage est vu', () async {
    final vision = await Vision.ouvrir();
    addTearDown(vision.fermer);
    final r = <String, Regard>{};
    for (final nom in [
      'corgi',
      'chat',
      'barque',
      'montagne',
      'riviere',
      'gateau',
      'p-courses',
      'p-ticket',
      'pizza',
      's1-a',
    ]) {
      final (l, h, rgba) = await pixels(nom);
      r[nom] = await vision.regarder(l, h, rgba);
    }
    for (final (a, b, autre) in [
      ('corgi', 'chat', 'barque'),
      ('montagne', 'riviere', 'gateau'),
      ('p-courses', 'p-ticket', 'pizza'),
    ]) {
      expect(
        proximite(r[a]!, r[b]!),
        greaterThan(proximite(r[a]!, r[autre]!) + .2),
        reason: '$a, $b, $autre',
      );
    }
    expect(r['s1-a']!.visage, isTrue);
    expect(r['pizza']!.visage, isFalse);
    expect(r['montagne']!.visage, isFalse);
  });

  test('une image abîmée échoue seule, la suivante passe', () async {
    final vision = await Vision.ouvrir();
    addTearDown(vision.fermer);
    await expectLater(
      vision.regarder(10, 10, Uint8List(3)),
      throwsA(isA<StateError>()),
    );
    final (l, h, rgba) = await pixels('lac');
    expect((await vision.regarder(l, h, rgba)).vecteur, hasLength(64));
  });

  test('réduire garde les couleurs, et l’image entière au besoin', () {
    // Gauche rouge, droite bleue, deux fois plus large que haute.
    final rgba = Uint8List(8 * 4 * 4);
    for (var i = 0; i < 32; i++) {
      rgba.setAll(i * 4, i % 8 < 4 ? [255, 0, 0, 255] : [0, 0, 255, 255]);
    }
    final etiree = reduire(rgba, 8, 4, 2);
    expect(etiree, [1, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 1]);
    final entiere = reduire(rgba, 8, 4, 4, entiere: true, de: -1, a: 1);
    expect(entiere.sublist(0, 12), everyElement(-1), reason: 'bande noire');
    expect(entiere.sublist(12, 15), [1, -1, -1]);
    expect(entiere.sublist(21, 24), [-1, -1, 1]);
  });
}
