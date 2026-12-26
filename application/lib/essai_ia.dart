import 'package:shared_preferences/shared_preferences.dart';

import 'gouts.dart';

/// Empêche les modèles d'image de fermer l'application à chaque ouverture.
///
/// Un arrêt dans leur code natif échappe aux `try`. Une note est donc posée
/// avant de charger les modèles, et retirée dès qu'une photo est regardée. Si elle est
/// encore là à l'ouverture suivante, l'application s'est fermée entre-temps :
/// elle s'ouvre sans les modèles. Un arrêt peut aussi venir d'ailleurs, donc
/// l'ouverture d'après réessaie. Au deuxième arrêt de suite, c'est fini.
class EssaiIa {
  EssaiIa({
    required Future<String?> Function() lire,
    required Future<void> Function(String etat) ecrire,
  }) : _lire = lire,
       _ecrire = ecrire;

  /// La clé change avec les modèles ou LiteRT : ils ont droit à un nouvel essai.
  factory EssaiIa.telephone() {
    const cle = 'essai_ia_v1';
    final prefs = SharedPreferencesAsync();
    return EssaiIa(
      lire: () => prefs.getString(cle),
      ecrire: (etat) => prefs.setString(cle, etat),
    );
  }

  static const arretsMax = 2;

  final Future<String?> Function() _lire;
  final Future<void> Function(String etat) _ecrire;

  int _arrets = 0;
  late Future<bool> _permis = _demander();

  /// Une photo a été regardée jusqu'au bout depuis l'ouverture.
  bool _reussi = false;
  Future<void> _precedent = Future.value();

  /// « essai 1 » : un essai en cours, après un arrêt. « repos 1 » : pas d'essai.
  Future<bool> _demander() async {
    final [etat, nombre] = (await _lire() ?? 'repos 0').split(' ');
    _arrets = int.parse(nombre);
    if (etat == 'essai') {
      await _ecrire('repos ${++_arrets}');
      return false;
    }
    return _arrets < arretsMax;
  }

  /// À la demande de la personne : oublie les arrêts passés.
  Future<void> reessayer() async {
    await _ecrire('repos ${_arrets = 0}');
    _permis = Future.value(true);
  }

  /// Rend le résultat de [regarder], ou échoue sans l'appeler. Jusqu'à la
  /// première réussite, les essais passent un par un, chacun avec sa note : une
  /// photo illisible échoue avant d'atteindre les modèles.
  Future<Regard> tenter(Future<Regard> Function() regarder) async {
    if (!await _permis) throw StateError('modèles arrêtés');
    if (_reussi) return regarder();
    final essai = _precedent.then((_) => _essayer(regarder));
    _precedent = essai.then((_) {}, onError: (_) {});
    return essai;
  }

  Future<Regard> _essayer(Future<Regard> Function() regarder) async {
    if (_reussi) return regarder();
    // Si la note ne peut pas être posée, pas d'essai : l'erreur remonte.
    await _ecrire('essai $_arrets');
    try {
      final regard = await regarder();
      _reussi = true;
      _arrets = 0;
      return regard;
    } finally {
      await _ecrire('repos $_arrets');
    }
  }
}
