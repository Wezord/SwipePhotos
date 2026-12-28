import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

// Ce que la personne écarte ou garde d'après l'image elle-même. Dart pur : ne
// lit aucune photo et ne supprime rien.
// Réglages mesurés par ingenieur/simulation/mesure_gouts.dart.

/// Ce que le modèle d'image a tiré d'une photo. On ne peut pas en refaire la
/// photo : [taille] nombres, qui rapprochent les sujets semblables.
class Regard {
  Regard(this.vecteur, {required this.visage})
    : assert(vecteur.length == taille);

  static const taille = 64;

  /// De longueur 127, à l'arrondi près.
  final Int8List vecteur;

  /// Vrai s'il y a peut-être un visage. Ne dit jamais de qui.
  final bool visage;

  /// Gardé : tous les choix sont réécrits à chaque fois.
  late final String texte = base64Encode([
    ...vecteur.buffer.asUint8List(vecteur.offsetInBytes, taille),
    visage ? 1 : 0,
  ]);

  /// Nul si le texte est abîmé.
  static Regard? depuisTexte(Object? texte) {
    if (texte is! String) return null;
    try {
      final octets = base64Decode(texte);
      if (octets.length != taille + 1) return null;
      return Regard(
        Int8List.fromList(octets.sublist(0, taille)),
        visage: octets[taille] != 0,
      );
    } on FormatException {
      return null;
    }
  }
}

/// Pourquoi une photo est suggérée, à montrer telle quelle à la personne.
abstract interface class Raison {}

/// « Parmi les [total] photos triées qui lui ressemblent le plus, vous en avez
/// écarté [ecartees]. »
class Ressemblance implements Raison {
  const Ressemblance({required this.ecartees, required this.total});

  final int ecartees;
  final int total;
}

/// Un choix déjà fait.
class _Exemple {
  _Exemple(this.id, this.regard, this.supprimer, this.note, this.suggere);

  final String id;
  final Regard regard;
  final bool supprimer;

  /// Ce que le modèle prévoyait AVANT ce choix. Nul s'il ne savait encore rien.
  final double? note;

  /// La photo était présentée comme une suggestion.
  final bool suggere;
}

/// Apprend à chaque choix, et ne se prononce qu'après avoir fait ses preuves :
/// chaque choix sert d'abord à vérifier ce que le modèle avait prévu.
class Gouts {
  Gouts();

  /// Avant, le modèle ne prévoit rien.
  static const debut = 20;

  /// Les plus anciens s'en vont : les goûts changent, et le calcul reste court.
  static const exemplesMax = 1000;
  static const _reapprendreTousLes = 10;

  /// Un seuil est sûr si, sur les [_fenetre] dernières photos qui l'ont
  /// dépassé, au moins [_justesse] ont été écartées, marge d'erreur comprise.
  static const _fenetre = 40;
  static const _preuvesMin = 10;

  /// Avant, rien ne peut être suggéré : il faut apprendre, puis faire ses preuves.
  static const choixMinimum = debut + _preuvesMin;
  static const _justesse = .7;
  static const _seuils = [.5, .55, .6, .65, .7, .75, .8, .85, .9, .95];

  /// La raison affichée doit être vraie : 5 photos voisines écartées sur 8.
  static const voisines = 8;
  static const voisinesEcartees = 5;

  /// Force de rappel vers « je ne sais pas ».
  static const _rappel = 1.0;

  static const _n = Regard.taille + 1; // le dernier poids est la tendance

  final _exemples = <String, _Exemple>{};
  Float64List? _poids;
  int _depuisApprentissage = 0;

  /// Change avec les choix : une photo peut alors recevoir un autre avis.
  int get version => _version;
  int _version = 0;

  int get total => _exemples.length;
  int get ecartees => _exemples.values.where((e) => e.supprimer).length;
  Iterable<String> get ids => _exemples.keys;

  /// Les derniers choix faits sur une suggestion : vrai si elle a été suivie.
  List<bool> get suggestionsJugees => [
    for (final e in _exemples.values)
      if (e.suggere) e.supprimer,
  ];

  /// Au-dessus, une photo peut être suggérée. Nul tant que rien n'est prouvé.
  double? get seuil => _seuil;
  double? _seuil;

  void noter(
    String id,
    Regard regard, {
    required bool supprimer,
    bool suggere = false,
  }) {
    _exemples.remove(id);
    _exemples[id] = _Exemple(id, regard, supprimer, prevoir(regard), suggere);
    while (_exemples.length > exemplesMax) {
      _exemples.remove(_exemples.keys.first);
    }
    _apresChoix();
  }

  void annuler(String id) {
    if (_exemples.remove(id) != null) _apprendre();
  }

  /// Changement d'avis : la prévision d'origine reste, jugée sur le nouvel avis.
  void changer(String id, {required bool supprimer}) {
    final e = _exemples[id];
    if (e == null || e.supprimer == supprimer) return;
    _exemples[id] = _Exemple(id, e.regard, supprimer, e.note, e.suggere);
    _apprendre();
  }

  void toutOublier() {
    _exemples.clear();
    _apprendre();
  }

  /// Oublie de quelles photos viennent ces choix, sans changer l'ordre.
  void anonymiser(Set<String> ids) {
    if (!ids.any(_exemples.containsKey)) return;
    final anciens = [..._exemples.values];
    _exemples.clear();
    var numero = 0;
    for (final e in anciens) {
      final anonyme = e.id.startsWith(_anonyme) || ids.contains(e.id);
      final id = anonyme ? '$_anonyme${numero++}' : e.id;
      _exemples[id] = _Exemple(id, e.regard, e.supprimer, e.note, e.suggere);
    }
    _version++; // à enregistrer
  }

  static const _anonyme = 'oubliee-';

  /// La probabilité d'écarter cette photo, entre 0 et 1.
  double? prevoir(Regard regard) {
    final w = _poids;
    if (w == null) return null;
    var z = w[_n - 1];
    for (var i = 0; i < Regard.taille; i++) {
      z += w[i] * regard.vecteur[i] / 127;
    }
    return _sigmoide(z);
  }

  /// Les avis déjà calculés, jusqu'au prochain choix qui apprend quelque chose :
  /// une grande galerie en demande des milliers à chaque appui.
  final _avis = Map<Regard, (Ressemblance?,)>.identity();

  /// La raison de suggérer cette photo, ou nul s'il ne faut pas la suggérer.
  Ressemblance? avis(Regard regard) =>
      (_avis[regard] ??= (_calculerAvis(regard),)).$1;

  Ressemblance? _calculerAvis(Regard regard) {
    final seuil = _seuil;
    if (seuil == null || regard.visage) return null;
    final note = prevoir(regard);
    if (note == null || note < seuil) return null;
    final raison = _voisinage(regard);
    return raison.ecartees >= voisinesEcartees ? raison : null;
  }

  Ressemblance _voisinage(Regard regard) {
    // Les plus proches d'abord ; la liste reste courte.
    final proches = <(int, bool)>[];
    for (final e in _exemples.values) {
      var s = 0;
      for (var i = 0; i < Regard.taille; i++) {
        s += regard.vecteur[i] * e.regard.vecteur[i];
      }
      if (proches.length == voisines && s <= proches.last.$1) continue;
      var place = proches.length;
      while (place > 0 && proches[place - 1].$1 < s) {
        place--;
      }
      proches.insert(place, (s, e.supprimer));
      if (proches.length > voisines) proches.removeLast();
    }
    return Ressemblance(
      ecartees: proches.where((p) => p.$2).length,
      total: proches.length,
    );
  }

  void _apresChoix() {
    // Le premier apprentissage vient à [debut] choix, puis tous les dix.
    if (++_depuisApprentissage >= _reapprendreTousLes ||
        _poids == null && _exemples.length >= debut) {
      _apprendre();
    } else {
      _prouver();
    }
  }

  void _apprendre() {
    _depuisApprentissage = 0;
    if (_exemples.length < debut) {
      _poids = null;
    } else {
      // Repartir des poids d'avant suffit presque : deux pas au lieu de six.
      final depart = _poids;
      _poids = _regression(depart ?? Float64List(_n), depart == null ? 6 : 2);
    }
    _prouver();
  }

  void _prouver() {
    _version++;
    _avis.clear();
    _seuil = null;
    final notees = [
      for (final e in _exemples.values)
        // Un visage n'est jamais suggéré : il ne prouve rien.
        if (e.note != null && !e.regard.visage) e,
    ];
    for (final s in _seuils) {
      var n = 0, justes = 0;
      for (final e in notees.reversed) {
        if (e.note! < s) continue;
        n++;
        if (e.supprimer) justes++;
        if (n == _fenetre) break;
      }
      if (n < _preuvesMin) return;
      final part = justes / n;
      final marge = .5 * math.sqrt(math.max(part * (1 - part), .05) / n);
      if (part - marge >= _justesse) {
        _seuil = s;
        return;
      }
    }
  }

  /// Régression logistique, par la méthode de Newton. Quelques millisecondes.
  Float64List _regression(Float64List depart, int pas) {
    final w = Float64List.fromList(depart);
    final x = Float64List(_n)..[_n - 1] = 1;
    for (var tour = 0; tour < pas; tour++) {
      final g = Float64List(_n);
      final h = Float64List(_n * _n);
      for (final e in _exemples.values) {
        var z = w[_n - 1];
        for (var i = 0; i < Regard.taille; i++) {
          x[i] = e.regard.vecteur[i] / 127;
          z += w[i] * x[i];
        }
        final p = _sigmoide(z);
        final ecart = p - (e.supprimer ? 1 : 0);
        final poids = math.max(p * (1 - p), 1e-4);
        for (var i = 0; i < _n; i++) {
          g[i] += ecart * x[i];
          final f = poids * x[i];
          for (var j = 0; j <= i; j++) {
            h[i * _n + j] += f * x[j];
          }
        }
      }
      for (var i = 0; i < _n; i++) {
        final r = i == _n - 1 ? .01 : _rappel;
        g[i] += r * w[i];
        h[i * _n + i] += r;
      }
      _resoudre(h, g);
      for (var i = 0; i < _n; i++) {
        w[i] -= g[i];
      }
    }
    return w;
  }

  /// Remplace [b] par la solution de h·x = b (Cholesky, moitié basse de [h]).
  static void _resoudre(Float64List h, Float64List b) {
    for (var i = 0; i < _n; i++) {
      for (var j = 0; j <= i; j++) {
        var s = h[i * _n + j];
        for (var k = 0; k < j; k++) {
          s -= h[i * _n + k] * h[j * _n + k];
        }
        h[i * _n + j] = i == j
            ? math.sqrt(math.max(s, 1e-9))
            : s / h[j * _n + j];
      }
    }
    for (var i = 0; i < _n; i++) {
      for (var k = 0; k < i; k++) {
        b[i] -= h[i * _n + k] * b[k];
      }
      b[i] /= h[i * _n + i];
    }
    for (var i = _n - 1; i >= 0; i--) {
      for (var k = i + 1; k < _n; k++) {
        b[i] -= h[k * _n + i] * b[k];
      }
      b[i] /= h[i * _n + i];
    }
  }

  static double _sigmoide(double z) => 1 / (1 + math.exp(-z.clamp(-30, 30)));

  Map<String, Object> versJson() => {
    'version': 1,
    'exemples': [
      for (final e in _exemples.values)
        {
          'id': e.id,
          'regard': e.regard.texte,
          'supprimer': e.supprimer,
          'note': ?e.note,
          if (e.suggere) 'suggere': true,
        },
    ],
  };

  /// Ce qui est illisible est ignoré : au pire, il apprend un peu moins.
  factory Gouts.depuisJson(Object? json) {
    final lu = Gouts();
    if (json case {'exemples': final List exemples}) {
      for (final e in exemples) {
        if (e case {'id': final String id, 'supprimer': final bool supprimer}) {
          final regard = Regard.depuisTexte(e['regard']);
          if (regard == null) continue;
          final note = switch (e['note']) {
            final num n when n >= 0 && n <= 1 => n.toDouble(),
            _ => null,
          };
          lu._exemples[id] = _Exemple(
            id,
            regard,
            supprimer,
            note,
            e['suggere'] == true,
          );
        }
      }
    }
    lu._apprendre();
    return lu;
  }
}
