import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_litert/native.dart';

import 'gouts.dart';

// Les modèles d'image, livrés dans l'application. Rien n'est téléchargé et
// aucune photo ne sort du téléphone.

/// Dans le doute, il y a un visage. À ce réglage, une photo sans personne sur
/// cinq passe pour un portrait, donc n'est pas suggérée.
const _seuilVisage = .5;

/// Fait tourner les modèles sur un autre fil, gardé ouvert : les charger prend
/// bien plus de temps que de regarder une photo.
class Vision {
  Vision._(this._demandes, this._reponses, this._fil) {
    _reponses.listen(_recevoir);
  }

  final SendPort _demandes;
  final Stream<Object?> _reponses;
  final Isolate _fil;
  final _attentes = <int, Completer<Regard>>{};
  int _numero = 0;

  static Future<Vision> ouvrir([AssetBundle? fichiers]) async {
    final source = fichiers ?? rootBundle;
    Future<Uint8List> lire(String nom) async {
      final d = await source.load('assets/ia/$nom');
      return d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes);
    }

    final modeles = await Future.wait([
      lire('images.tflite'),
      lire('visages_proches.tflite'),
      lire('visages_loin.tflite'),
      lire('projection.bin'),
    ]);
    final port = ReceivePort();
    final reponses = port.asBroadcastStream();
    final premiere = reponses.first;
    final fil = await Isolate.spawn(_travailler, (port.sendPort, modeles));
    switch (await premiere) {
      case final SendPort demandes:
        return Vision._(demandes, reponses, fil);
      case final erreur:
        port.close();
        throw StateError('Modèles illisibles : $erreur');
    }
  }

  /// [rgba] : l'image entière, en petit.
  Future<Regard> regarder(int largeur, int hauteur, Uint8List rgba) {
    final numero = _numero++;
    final attente = _attentes[numero] = Completer();
    _demandes.send((
      numero,
      largeur,
      hauteur,
      TransferableTypedData.fromList([rgba]),
    ));
    return attente.future;
  }

  void fermer() => _fil.kill();

  void _recevoir(Object? reponse) {
    switch (reponse) {
      case (final int numero, final Int8List vecteur, final bool visage):
        _attentes.remove(numero)?.complete(Regard(vecteur, visage: visage));
      case (final int numero, final String erreur):
        _attentes.remove(numero)?.completeError(StateError(erreur));
    }
  }

  static void _travailler((SendPort, List<Uint8List>) depart) {
    final (retour, fichiers) = depart;
    final _Modeles modeles;
    try {
      modeles = _Modeles(fichiers);
    } on Object catch (e) {
      retour.send('$e');
      return;
    }
    final demandes = ReceivePort();
    retour.send(demandes.sendPort);
    demandes.listen((demande) {
      final (numero, largeur, hauteur, pixels) =
          demande as (int, int, int, TransferableTypedData);
      try {
        final (vecteur, visage) = modeles.regarder(
          largeur,
          hauteur,
          pixels.materialize().asUint8List(),
        );
        retour.send((numero, vecteur, visage));
      } on Object catch (e) {
        retour.send((numero, '$e'));
      }
    });
  }
}

class _Modeles {
  _Modeles(List<Uint8List> f)
    : _images = _ouvrir(f[0]),
      _visages = [_ouvrir(f[1]), _ouvrir(f[2])],
      _projection = Float32List.sublistView(Uint8List.fromList(f[3])) {
    if (_projection.length != _sortie * (1 + Regard.taille)) {
      throw StateError('projection de ${_projection.length} valeurs');
    }
  }

  /// Nombre de valeurs rendues par le modèle d'image.
  static const _sortie = 1024;

  final Interpreter _images;
  final List<Interpreter> _visages;

  /// La moyenne, puis une ligne par nombre gardé.
  final Float32List _projection;

  static Interpreter _ouvrir(Uint8List modele) => Interpreter.fromBuffer(
    modele,
    // Un seul fil : l'analyse passe après les gestes.
    options: InterpreterOptions()..threads = 1,
  )..allocateTensors();

  (Int8List, bool) regarder(int largeur, int hauteur, Uint8List rgba) {
    if (largeur <= 0 || hauteur <= 0 || rgba.length < largeur * hauteur * 4) {
      throw StateError('image vide');
    }
    final sortie = _calculer(
      _images,
      reduire(rgba, largeur, hauteur, _cote(_images)),
    );
    if (sortie.length != _sortie) throw StateError('modèle inattendu');
    return (
      _resumer(sortie),
      // Le modèle attend une image entière, sans déformation.
      _visages.any(
        (m) => _voitUnVisage(
          m,
          reduire(
            rgba,
            largeur,
            hauteur,
            _cote(m),
            entiere: true,
            de: -1,
            a: 1,
          ),
        ),
      ),
    );
  }

  static int _cote(Interpreter m) => m.getInputTensor(0).shape[1];

  static Float32List _calculer(Interpreter m, Float32List image) {
    m.getInputTensor(0).data = Uint8List.sublistView(image);
    m.invoke();
    // Copié : la mémoire du modèle sert à la photo suivante.
    return Float32List.sublistView(
      Uint8List.fromList(m.getOutputTensor(0).data),
    );
  }

  static bool _voitUnVisage(Interpreter m, Float32List image) {
    _calculer(m, image);
    // Une sortie donne les positions (16 valeurs), l'autre la confiance.
    final notes = m.getOutputTensors().singleWhere((t) => t.shape.last == 1);
    final valeurs = Float32List.sublistView(Uint8List.fromList(notes.data));
    final limite = math.log(_seuilVisage / (1 - _seuilVisage));
    return valeurs.any((v) => v >= limite);
  }

  Int8List _resumer(Float32List valeurs) {
    var norme = 0.0;
    for (final v in valeurs) {
      norme += v * v;
    }
    norme = math.sqrt(norme);
    if (!norme.isFinite || norme == 0) throw StateError('image sans contenu');
    final resume = Float64List(Regard.taille);
    var longueur = 0.0;
    for (var i = 0; i < Regard.taille; i++) {
      var s = 0.0;
      final ligne = (i + 1) * _sortie;
      for (var j = 0; j < _sortie; j++) {
        s += (valeurs[j] / norme - _projection[j]) * _projection[ligne + j];
      }
      resume[i] = s;
      longueur += s * s;
    }
    longueur = math.max(math.sqrt(longueur), 1e-9);
    return Int8List.fromList([
      for (final r in resume) (r / longueur * 127).round(),
    ]);
  }
}

/// L'image ramenée à un carré de [cote] pixels, trois couleurs entre [de] et
/// [a]. Chaque pixel est la moyenne de ceux qu'il remplace.
///
/// [entiere] garde les proportions et comble le reste en noir ; sinon, l'image
/// est étirée.
Float32List reduire(
  Uint8List rgba,
  int largeur,
  int hauteur,
  int cote, {
  bool entiere = false,
  double de = 0,
  double a = 1,
}) {
  final echelle = cote / math.max(largeur, hauteur);
  final l = entiere ? math.max(1, (largeur * echelle).round()) : cote;
  final h = entiere ? math.max(1, (hauteur * echelle).round()) : cote;
  final gauche = (cote - l) ~/ 2, haut = (cote - h) ~/ 2;
  final image = Float32List(cote * cote * 3)..fillRange(0, cote * cote * 3, de);
  for (var y = 0; y < h; y++) {
    final y0 = y * hauteur ~/ h;
    final y1 = math.max(y0 + 1, (y + 1) * hauteur ~/ h);
    for (var x = 0; x < l; x++) {
      final x0 = x * largeur ~/ l;
      final x1 = math.max(x0 + 1, (x + 1) * largeur ~/ l);
      var r = 0, v = 0, b = 0;
      for (var j = y0; j < y1; j++) {
        for (
          var i = (j * largeur + x0) * 4;
          i < (j * largeur + x1) * 4;
          i += 4
        ) {
          r += rgba[i];
          v += rgba[i + 1];
          b += rgba[i + 2];
        }
      }
      final facteur = (a - de) / (255 * (x1 - x0) * (y1 - y0));
      final place = ((haut + y) * cote + gauche + x) * 3;
      image[place] = de + r * facteur;
      image[place + 1] = de + v * facteur;
      image[place + 2] = de + b * facteur;
    }
  }
  return image;
}
