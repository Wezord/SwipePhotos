import 'dart:math' as math;
import 'dart:typed_data';

// Photos semblables : prises presque en même temps et montrant la même chose.
// Seuils réglés sur les séries de la maquette : à revoir sur de vraies galeries.

/// Écart maximal entre deux photos d'un même groupe.
const ecartMaximal = Duration(minutes: 2);

const _n = 32;

/// Résumé d'une image, calculé sur le téléphone et jamais enregistré.
class Signature {
  Signature._(this._gris, this._teinte, this.nettete, this.brule);

  /// [_n] x [_n] niveaux de gris.
  final Uint8List _gris;

  /// Part de rouge, de vert et de bleu, insensible à la luminosité.
  final List<double> _teinte;

  /// Contraste des détails. Ne compare que des images d'un même groupe.
  final double nettete;

  /// Part de l'image entièrement blanche, entre 0 et 1.
  final double brule;

  /// Luminosité moyenne, de 0 à 255.
  late final double clarte =
      _gris.fold(0, (somme, g) => somme + g) / _gris.length;

  factory Signature.depuisRgba(int largeur, int hauteur, Uint8List rgba) {
    if (largeur < _n || hauteur < _n) throw ArgumentError('image trop petite');
    final sommes = Float64List(_n * _n);
    final nombres = Int32List(_n * _n);
    final gris = Float64List(largeur * hauteur);
    var r = 0.0, v = 0.0, b = 0.0;
    var blancs = 0;
    for (var y = 0, i = 0; y < hauteur; y++) {
      final ligne = y * _n ~/ hauteur * _n;
      for (var x = 0; x < largeur; x++, i++) {
        final j = i * 4;
        r += rgba[j];
        v += rgba[j + 1];
        b += rgba[j + 2];
        final g = (rgba[j] + 2 * rgba[j + 1] + rgba[j + 2]) / 4;
        gris[i] = g;
        if (g > 250) blancs++;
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
    return Signature._(
      Uint8List.fromList([for (final s in sommes) s.round()]),
      [3 * r / total, 3 * v / total, 3 * b / total],
      details / (largeur * hauteur),
      blancs / (largeur * hauteur),
    );
  }

  /// [strict] pour les captures : deux conversations se ressemblent de loin.
  bool ressembleA(Signature autre, {bool strict = false}) {
    for (var i = 0; i < 3; i++) {
      final ecart = (_teinte[i] - autre._teinte[i]).abs();
      if (ecart > (strict ? .05 : .1)) return false;
    }
    if (strict) {
      final a = Float64List.fromList([for (final g in _gris) g.toDouble()]);
      final b = Float64List.fromList([
        for (final g in autre._gris) g.toDouble(),
      ]);
      return _correlation(a, b, _n * _n) >= .97;
    }
    return _memeCadrage(_blocs, autre._blocs, .85) ||
        _memeCadrage(autre._blocs, _blocs, .85);
  }

  /// Moyennes des carrés de 2 x 2, rangées par leur coin haut gauche. Calculées
  /// une fois : une comparaison les relit des dizaines de milliers de fois, sur
  /// le fil de l'écran.
  late final Uint8List _blocs = () {
    final blocs = Uint8List(_n * _n);
    for (var y = 0; y < _n - 1; y++) {
      for (var i = y * _n; i < y * _n + _n - 1; i++) {
        blocs[i] =
            (_gris[i] + _gris[i + 1] + _gris[i + _n] + _gris[i + _n + 1]) ~/ 4;
      }
    }
    return blocs;
  }();

  static const _cases = _n ~/ 2;

  /// Pour chaque zoom, puis chaque décalage de -2 à 2 : où lire chaque case.
  /// Une valeur hors de l'image est à ignorer.
  static final List<List<List<int>>> _cadrages = [
    for (final zoom in const [.84, .92, 1.0, 1.09, 1.19])
      [
        for (var decalage = -2; decalage <= 2; decalage++)
          [
            for (var i = 0; i < _cases; i++)
              ((((i + .5) / _cases - .5) * zoom + .5 + decalage / _cases) * _n)
                      .round() -
                  1,
          ],
      ],
  ];

  /// Vrai si les images ont le même cadrage, à un petit zoom ou un petit
  /// déplacement près. S'arrête au premier cadrage qui convient.
  static bool _memeCadrage(Uint8List a, Uint8List b, double seuil) {
    final pa = Float64List(_cases * _cases), pb = Float64List(_cases * _cases);
    for (final places in _cadrages) {
      for (final xs in places) {
        for (final ys in places) {
          var n = 0;
          for (var i = 0; i < _cases; i++) {
            if (ys[i] < 0 || ys[i] > _n - 2) continue;
            for (var j = 0; j < _cases; j++) {
              if (xs[j] < 0 || xs[j] > _n - 2) continue;
              pa[n] = a[2 * i * _n + 2 * j].toDouble();
              pb[n++] = b[ys[i] * _n + xs[j]].toDouble();
            }
          }
          // Trop peu de surface commune pour conclure.
          if (n >= 150 && _correlation(pa, pb, n) >= seuil) return true;
        }
      }
    }
    return false;
  }

  /// Sur les [n] premières valeurs, entre -1 et 1.
  static double _correlation(Float64List a, Float64List b, int n) {
    var ma = 0.0, mb = 0.0;
    for (var i = 0; i < n; i++) {
      ma += a[i];
      mb += b[i];
    }
    ma /= n;
    mb /= n;
    var ab = 0.0, aa = 0.0, bb = 0.0;
    for (var i = 0; i < n; i++) {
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

/// Ce qui se mesure sans savoir ce que montre la photo.
typedef Qualite = ({int points, double nettete, double clarte, double brule});

enum Remarque { plusNette, moinsNette, plusPetite, sombre, claire }

/// Des conseils sur un groupe, dans l'ordre de ses photos. [meilleure] est nulle
/// quand rien ne départage clairement : mieux vaut le dire que d'en désigner une.
typedef Avis = ({int? meilleure, List<Set<Remarque>> remarques});

/// Compare les photos entre elles : une scène sombre n'est pas un défaut si
/// toutes le sont. Les visages et les yeux ne sont pas regardés.
Avis donnerAvis(List<Qualite> groupe) {
  final points = groupe.map((q) => q.points).reduce(math.max);
  final clarte = groupe.map((q) => q.clarte).reduce(math.max);
  final brule = groupe.map((q) => q.brule).reduce(math.min);
  final remarques = [
    for (final q in groupe)
      {
        if (q.points < .9 * points) Remarque.plusPetite,
        if (q.clarte < 50 && q.clarte < clarte - 30) Remarque.sombre,
        if (q.brule > .25 && q.brule > brule + .15) Remarque.claire,
      },
  ];
  // Une copie réduite n'est jamais dite la plus nette.
  final pleines = [
    for (var i = 0; i < groupe.length; i++)
      if (!remarques[i].contains(Remarque.plusPetite)) i,
  ]..sort((a, b) => groupe[b].nettete.compareTo(groupe[a].nettete));
  final nettete = groupe[pleines.first].nettete;
  final saines = [
    for (final i in pleines)
      if (remarques[i].isEmpty) i,
  ];
  // Deux images sans détail (ciel, mur) ne se départagent pas.
  final netteClaire =
      nettete > 0 &&
      pleines.length > 1 &&
      nettete >= 1.2 * groupe[pleines[1]].nettete;
  for (final (i, q) in groupe.indexed) {
    if (netteClaire && i == pleines.first) {
      remarques[i].add(Remarque.plusNette);
    } else if (nettete > 0 && nettete >= 1.5 * q.nettete) {
      remarques[i].add(Remarque.moinsNette);
    }
  }
  final int? meilleure = switch (saines) {
    [final seule] when groupe[seule].nettete >= .8 * nettete => seule,
    [final premiere, _, ...] when netteClaire && premiere == pleines.first =>
      premiere,
    _ => null,
  };
  return (meilleure: meilleure, remarques: remarques);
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
