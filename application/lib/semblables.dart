import 'dart:math' as math;
import 'dart:typed_data';

// Photos semblables : prises presque en même temps et montrant la même chose.
// Seuils réglés sur les séries de la maquette : à revoir sur de vraies galeries.

/// Écart maximal entre deux photos d'un même groupe.
const ecartMaximal = Duration(minutes: 2);

const _n = 32;

/// Résumé d'une image, calculé sur le téléphone et jamais enregistré.
class Signature {
  Signature._(this._gris, this._teinte, this.nettete);

  /// [_n] x [_n] niveaux de gris.
  final Float64List _gris;

  /// Part de rouge, de vert et de bleu, insensible à la luminosité.
  final List<double> _teinte;

  /// Contraste des détails. Ne compare que des images d'un même groupe.
  final double nettete;

  factory Signature.depuisRgba(int largeur, int hauteur, Uint8List rgba) {
    if (largeur < _n || hauteur < _n) throw ArgumentError('image trop petite');
    final sommes = Float64List(_n * _n);
    final nombres = Int32List(_n * _n);
    final gris = Float64List(largeur * hauteur);
    var r = 0.0, v = 0.0, b = 0.0;
    for (var y = 0, i = 0; y < hauteur; y++) {
      final ligne = y * _n ~/ hauteur * _n;
      for (var x = 0; x < largeur; x++, i++) {
        final j = i * 4;
        r += rgba[j];
        v += rgba[j + 1];
        b += rgba[j + 2];
        final g = (rgba[j] + 2 * rgba[j + 1] + rgba[j + 2]) / 4;
        gris[i] = g;
        final c = ligne + x * _n ~/ largeur;
        sommes[c] += g;
        nombres[c]++;
      }
    }
    for (var c = 0; c < sommes.length; c++) {
      sommes[c] /= nombres[c];
    }
    var details = 0.0;
    for (var y = 1; y < hauteur - 1; y++) {
      for (var x = 1; x < largeur - 1; x++) {
        final i = y * largeur + x;
        final d =
            4 * gris[i] -
            gris[i - 1] -
            gris[i + 1] -
            gris[i - largeur] -
            gris[i + largeur];
        details += d * d;
      }
    }
    final total = math.max(1, r + v + b);
    return Signature._(sommes, [
      3 * r / total,
      3 * v / total,
      3 * b / total,
    ], details / (largeur * hauteur));
  }

  /// [strict] pour les captures : deux conversations se ressemblent de loin.
  bool ressembleA(Signature autre, {bool strict = false}) {
    for (var i = 0; i < 3; i++) {
      final ecart = (_teinte[i] - autre._teinte[i]).abs();
      if (ecart > (strict ? .05 : .1)) return false;
    }
    if (strict) return _correlation(_gris, autre._gris) >= .97;
    return _meilleure(_gris, autre._gris) >= .85 ||
        _meilleure(autre._gris, _gris) >= .85;
  }

  /// Le même cadrage à un petit zoom ou un petit déplacement près.
  static double _meilleure(Float64List a, Float64List b) {
    double bloc(Float64List g, int y, int x) =>
        (g[y * _n + x] +
            g[y * _n + x + 1] +
            g[(y + 1) * _n + x] +
            g[(y + 1) * _n + x + 1]) /
        4;
    const cases = _n ~/ 2;
    var meilleure = -1.0;
    for (final zoom in const [.84, .92, 1.0, 1.09, 1.19]) {
      List<int> places(int decalage) => [
        for (var i = 0; i < cases; i++)
          ((((i + .5) / cases - .5) * zoom + .5 + decalage / cases) * _n)
                  .round() -
              1,
      ];
      for (var dx = -2; dx <= 2; dx++) {
        final xs = places(dx);
        for (var dy = -2; dy <= 2; dy++) {
          final ys = places(dy);
          final pa = <double>[], pb = <double>[];
          for (var i = 0; i < cases; i++) {
            if (ys[i] < 0 || ys[i] > _n - 2) continue;
            for (var j = 0; j < cases; j++) {
              if (xs[j] < 0 || xs[j] > _n - 2) continue;
              pa.add(bloc(a, 2 * i, 2 * j));
              pb.add(bloc(b, ys[i], xs[j]));
            }
          }
          if (pa.length < 150) continue;
          meilleure = math.max(meilleure, _correlation(pa, pb));
        }
      }
    }
    return meilleure;
  }

  static double _correlation(List<double> a, List<double> b) {
    var ma = 0.0, mb = 0.0;
    for (var i = 0; i < a.length; i++) {
      ma += a[i];
      mb += b[i];
    }
    ma /= a.length;
    mb /= b.length;
    var ab = 0.0, aa = 0.0, bb = 0.0;
    for (var i = 0; i < a.length; i++) {
      final x = a[i] - ma, y = b[i] - mb;
      ab += x * y;
      aa += x * x;
      bb += y * y;
    }
    // Deux images unies (tout noir) n'apprennent rien : pas de groupe.
    final norme = math.sqrt(aa * bb);
    return norme < 1 ? -1 : ab / norme;
  }
}

/// Le groupe de [depart] : chaque photo ressemble à TOUTES les autres, pour ne
/// pas enchaîner des photos de plus en plus différentes.
List<T> formerGroupe<T>(
  T depart,
  Iterable<T> autres,
  bool Function(T, T) proche, {
  int maximum = 12,
}) {
  final groupe = [depart];
  for (final p in autres) {
    if (groupe.length >= maximum) break;
    if (groupe.every((q) => proche(p, q))) groupe.add(p);
  }
  return groupe;
}

/// Les photos à retirer de [lot] pour qu'il reste une copie de chaque groupe.
///
/// [copies] associe une photo supprimée « parce qu'on en garde une autre » aux
/// photos de son groupe. Une photo absente de [copies] a été choisie pour
/// elle-même : ce geste explicite est respecté. [reste] dit si une photo hors
/// du lot est vraiment encore dans la galerie.
Set<String> copiesARetenir(
  List<String> lot,
  Map<String, Iterable<String>> copies,
  bool Function(String) reste,
) {
  final part = lot.toSet();
  final retenues = <String>{};
  for (final p in lot) {
    final groupe = copies[p];
    if (groupe == null) continue;
    final survivante = groupe.any(
      (q) => q != p && !part.contains(q) && (retenues.contains(q) || reste(q)),
    );
    if (survivante) continue;
    part.remove(p);
    retenues.add(p);
  }
  return retenues;
}
