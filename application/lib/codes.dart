import 'dart:math' as math;
import 'dart:typed_data';

import 'package:zxing_lib/common.dart';
import 'package:zxing_lib/qrcode.dart';
import 'package:zxing_lib/zxing.dart';

/// Vrai si l'image montre un code QR ou un code-barres : billet, carte
/// d'embarquement, colis à retirer, coupon.
///
/// Dans le doute, la réponse est oui : l'image ne sera pas suggérée. Il suffit
/// donc de repérer un code, même abîmé ou illisible. Rien n'est lu, conservé
/// ni envoyé. Calcul long, à lancer hors du fil de l'écran.
bool contientUnCode(int largeur, int hauteur, Uint8List luminances) {
  final source = RGBLuminanceSource.orig(largeur, hauteur, luminances);
  // Nos repères d'abord, plus tolérants que la bibliothèque. L'image inversée
  // sert aux codes clairs sur fond sombre.
  for (final vue in <LuminanceSource>[source, source.invert()]) {
    final BitMatrix points;
    try {
      points = BinaryBitmap(HybridBinarizer(vue)).blackMatrix;
    } on ReaderException {
      continue;
    }
    if (_qr(points) || _motifFixe(points)) return true;
  }
  for (final binaire in [
    HybridBinarizer(source),
    GlobalHistogramBinarizer(source),
  ]) {
    try {
      MultiFormatReader().decode(
        BinaryBitmap(binaire),
        DecodeHint(
          tryHarder: true,
          alsoInverted: true,
          possibleFormats: [
            for (final f in BarcodeFormat.values)
              // Trop court : des lignes de texte passent pour un UPC-E.
              if (f != BarcodeFormat.upcE) f,
          ],
        ),
      );
      return true;
    } on ReaderException {
      // Pas de code lisible.
    }
  }
  return false;
}

/// Les trois repères d'un code QR, même si son contenu est illisible.
bool _qr(BitMatrix points) {
  try {
    final r = FinderPatternFinder(
      points,
    ).find(const DecodeHint(tryHarder: true));
    final reperes = [r.topLeft, r.topRight, r.bottomLeft];
    final modules = [for (final p in reperes) p.estimatedModuleSize];
    if (modules.reduce(math.max) > 1.4 * modules.reduce(math.min)) return false;
    // Un angle droit et deux côtés égaux, assez longs pour un code.
    final ax = r.topRight.x - r.topLeft.x, ay = r.topRight.y - r.topLeft.y;
    final bx = r.bottomLeft.x - r.topLeft.x, by = r.bottomLeft.y - r.topLeft.y;
    final a = math.sqrt(ax * ax + ay * ay), b = math.sqrt(bx * bx + by * by);
    return (a - b).abs() < .15 * a &&
        (ax * bx + ay * by).abs() < .15 * a * b &&
        a > 11 * modules.first;
  } on ReaderException {
    return false;
  }
}

/// Largeurs des bandes au début de chaque ligne d'un PDF417, en modules.
const _debutPdf417 = [8, 1, 1, 1, 1, 1, 1, 3];

/// Le motif fixe d'un Aztec, d'un DataMatrix ou d'un PDF417. La bibliothèque ne
/// cherche les deux premiers qu'au centre de l'image, et manque parfois le
/// dernier. Sur une capture, un code est bien droit.
bool _motifFixe(BitMatrix points) {
  bool noir(double x, double y) =>
      x >= 0 &&
      y >= 0 &&
      x < points.width &&
      y < points.height &&
      points.get(x.floor(), y.floor());

  /// Colonne -> lignes de suite où commence un PDF417.
  var pdf417 = <int, int>{};
  final debuts = <int>[]; // où la couleur change, en commençant par un noir
  for (var y = 0; y < points.height; y++) {
    debuts.clear();
    var avant = false;
    for (var x = 0; x < points.width; x++) {
      final ici = points.get(x, y);
      if (ici != avant) debuts.add(x);
      avant = ici;
    }
    final lignes = <int, int>{};
    for (var i = 0; i + 8 < debuts.length; i += 2) {
      final module = (debuts[i + 8] - debuts[i]) / 17;
      if (module < 1) continue;
      var juste = true;
      for (var k = 0; juste && k < 8; k++) {
        final bande = debuts[i + k + 1] - debuts[i + k];
        juste =
            (bande - _debutPdf417[k] * module).abs() <=
            math.max(.5, module * .4);
      }
      if (!juste) continue;
      final x = debuts[i];
      final suite =
          1 +
          [for (var d = -1; d <= 1; d++) pdf417[x + d] ?? 0].reduce(math.max);
      if (suite >= 12) return true;
      lignes[x] = suite;
    }
    pdf417 = lignes;
    // Neuf bandes égales, noire au départ : cible d'Aztec ou bord de DataMatrix.
    for (var i = 0; i + 9 < debuts.length; i += 2) {
      final module = (debuts[i + 9] - debuts[i]) / 9;
      if (module < 2) continue;
      var egales = true;
      for (var k = 0; egales && k < 9; k++) {
        final bande = debuts[i + k + 1] - debuts[i + k];
        egales = (bande - module).abs() <= math.max(1, module * .35);
      }
      if (!egales) continue;
      final x = debuts[i].toDouble();
      if (_cibleAztec(noir, x + 4.5 * module, y + .5, module) ||
          _bordsDataMatrix(noir, x, y + .5, module)) {
        return true;
      }
    }
  }
  return false;
}

/// Des carrés emboîtés, noirs et blancs en alternance, autour de ([x], [y]).
bool _cibleAztec(
  bool Function(double, double) noir,
  double x,
  double y,
  double module,
) {
  // La ligne peut passer n'importe où dans le module du centre.
  for (final decalage in [0.0, -.3, .3]) {
    var juste = true;
    for (var rayon = 0; juste && rayon <= 4; rayon++) {
      for (var k = -rayon; juste && k <= rayon; k++) {
        for (final (dx, dy) in [
          (k, -rayon),
          (k, rayon),
          (-rayon, k),
          (rayon, k),
        ]) {
          if (noir(x + dx * module, y + (dy + decalage) * module) !=
              rayon.isEven) {
            juste = false;
            break;
          }
        }
      }
    }
    if (juste) return true;
  }
  return false;
}

/// Bord du haut en pointillé depuis ([x], [y]), bords gauche et bas pleins,
/// bord droit en pointillé.
bool _bordsDataMatrix(
  bool Function(double, double) noir,
  double x,
  double y,
  double module,
) {
  bool en(int colonne, double ligne) =>
      noir(x + (colonne + .5) * module, y + ligne * module);
  var largeur = 0;
  while (en(largeur, 0) && !en(largeur + 1, 0)) {
    largeur += 2;
  }
  if (largeur < 10) return false;
  var hauteur = 0;
  while (hauteur <= 144 && en(0, hauteur.toDouble())) {
    hauteur++;
  }
  if (hauteur < 8 || hauteur > 144) return false;
  for (var c = 0; c < largeur; c++) {
    if (!en(c, hauteur - 1)) return false;
  }
  var alternances = 0;
  for (var l = 1; l < hauteur; l++) {
    if (en(largeur - 1, l.toDouble()) == l.isOdd) alternances++;
  }
  return alternances >= (hauteur - 1) * .9;
}

/// Niveaux de gris d'une image RGBA.
Uint8List luminancesDepuisRgba(Uint8List rgba) {
  final gris = Uint8List(rgba.length ~/ 4);
  for (var i = 0, j = 0; i < gris.length; i++, j += 4) {
    gris[i] = (rgba[j] + 2 * rgba[j + 1] + rgba[j + 2]) >> 2;
  }
  return gris;
}
