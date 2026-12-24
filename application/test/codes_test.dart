import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:swipe_photos/codes.dart';
import 'package:zxing_lib/common.dart';
import 'package:zxing_lib/zxing.dart';

const largeur = 740, hauteur = 1600;

/// Une fausse capture d'écran : lignes de texte et vignettes.
Uint8List capture(int graine) {
  final h = Random(graine);
  final sombre = graine.isOdd;
  final p = Uint8List(largeur * hauteur)
    ..fillRange(0, largeur * hauteur, sombre ? 18 : 250);
  for (var y = 60; y < 1550; y += 26 + h.nextInt(30)) {
    if (h.nextInt(6) == 0) {
      final haut = min(200, 1590 - y);
      for (var a = 0; a < haut; a++) {
        for (var x = 40; x < 700; x++) {
          p[(y + a) * largeur + x] =
              (120 + 80 * sin(x / 37 + a / 23) + h.nextInt(30)).round();
        }
      }
      y += haut;
      continue;
    }
    for (var x = 40; x < 100 + h.nextInt(600);) {
      final large = 2 + h.nextInt(4);
      for (var a = 0; a < 14; a++) {
        if (h.nextInt(4) == 0) continue;
        p.fillRange(
          (y + a) * largeur + x,
          (y + a) * largeur + min(x + large, 739),
          sombre ? 230 : 30,
        );
      }
      x += large + 1 + h.nextInt(5);
    }
  }
  return p;
}

BitMatrix code(BarcodeFormat format, int taille) => MultiFormatWriter().encode(
  format == BarcodeFormat.ean13 ? '5901234123457' : 'BILLET-2026-ABCD-12345',
  format,
  taille,
  const {
        BarcodeFormat.pdf417,
        BarcodeFormat.code128,
        BarcodeFormat.ean13,
      }.contains(format)
      ? taille ~/ 2
      : taille,
);

/// Pose le code sur un cadre blanc, avec du bruit, et parfois un trou.
void poser(
  Uint8List p,
  BitMatrix m,
  int gauche,
  int haut, {
  bool inverse = false,
  bool troue = false,
}) {
  final h = Random(1);
  for (var y = -20; y < m.height + 20; y++) {
    for (var x = -20; x < m.width + 20; x++) {
      final dedans = x >= 0 && y >= 0 && x < m.width && y < m.height;
      final trou =
          troue &&
          (x - m.width / 2).abs() < m.width * .1 &&
          (y - m.height / 2).abs() < m.height * .1;
      final noir = dedans && (trou || m.get(x, y));
      final v = (noir != inverse ? 25 : 230) + h.nextInt(17) - 8;
      p[(haut + y) * largeur + gauche + x] = v;
    }
  }
}

bool vu(Uint8List p) => contientUnCode(largeur, hauteur, p);

void main() {
  for (final format in [
    BarcodeFormat.qrCode,
    BarcodeFormat.aztec,
    BarcodeFormat.dataMatrix,
    BarcodeFormat.pdf417,
    BarcodeFormat.code128,
    BarcodeFormat.ean13,
  ]) {
    test('${format.name} : repéré partout, à plusieurs tailles', () {
      final h = Random(7);
      for (final taille in [if (format != BarcodeFormat.ean13) 160, 240, 420]) {
        for (var essai = 0; essai < 4; essai++) {
          final p = capture(essai);
          final m = code(format, taille);
          final x = 20 + h.nextInt(largeur - m.width - 40);
          final y = 20 + h.nextInt(hauteur - m.height - 40);
          poser(p, m, x, y);
          expect(vu(p), isTrue, reason: '$taille px en $x,$y');
        }
      }
    });
  }

  test('un code clair sur fond sombre est repéré', () {
    for (final format in [BarcodeFormat.qrCode, BarcodeFormat.aztec]) {
      final p = capture(1);
      poser(p, code(format, 240), 60, 900, inverse: true);
      expect(vu(p), isTrue, reason: format.name);
    }
  });

  test('un code QR illisible compte quand même', () {
    final p = capture(0);
    poser(p, code(BarcodeFormat.qrCode, 300), 200, 300, troue: true);
    expect(vu(p), isTrue);
  });

  test('une capture sans code reste ordinaire', () {
    final prises = [
      for (var g = 0; g < 40; g++)
        if (vu(capture(g))) g,
    ];
    expect(prises, isEmpty);
  });

  test('les niveaux de gris gardent l’ordre des pixels', () {
    final rgba = Uint8List.fromList([255, 255, 255, 255, 0, 0, 0, 255]);
    expect(luminancesDepuisRgba(rgba), [255, 0]);
  });
}
