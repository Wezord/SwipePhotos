import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Garde les choix entre deux ouvertures (empreinte de la photo -> à supprimer)
/// et ce que l'application a retenu des habitudes.
///
/// Suffisant pour le prototype. L'architecture prévoit une base SQLite.
abstract class Memoire {
  Future<Map<String, bool>> lire();
  Future<void> ecrire(Map<String, bool> choix);
  Future<Object?> lireHabitudes();
  Future<void> ecrireHabitudes(Object habitudes);

  /// Photos envoyées à la corbeille par l'application, et place libérée.
  Future<Object?> lireCorbeille();
  Future<void> ecrireCorbeille(Object corbeille);

  /// Captures déjà analysées -> montre un code. Peut se perdre sans danger.
  Future<Object?> lireCodes();
  Future<void> ecrireCodes(Object codes);

  /// Ce que les images ont appris des choix.
  Future<Object?> lireGouts();
  Future<void> ecrireGouts(Object gouts);

  /// Photos déjà regardées -> leur résumé. Peut se perdre sans danger.
  Future<Object?> lireRegards();
  Future<void> ecrireRegards(Object regards);

  /// Pour chaque dossier, les photos à y déplacer ou laissées où elles sont.
  Future<Object?> lireRangement();
  Future<void> ecrireRangement(Object rangement);

  /// La réponse à « Ajouter vos vidéos ? ». Nulle si la question est à poser.
  Future<bool?> lireReponse();
  Future<void> ecrireReponse(bool oui);
}

class MemoireTelephone implements Memoire {
  /// [prefixe] sépare la mémoire des vidéos de celle des photos.
  MemoireTelephone([this._prefixe = '']);

  final String _prefixe;
  late final _cle = '${_prefixe}choix_v1';
  late final _cleHabitudes = '${_prefixe}habitudes_v1';
  late final _cleCorbeille = '${_prefixe}corbeille_v1';
  late final _cleCodes = '${_prefixe}codes_v1';
  late final _cleReponse = '${_prefixe}reponse_v1';
  final _prefs = SharedPreferencesAsync();

  @override
  Future<Map<String, bool>> lire() async {
    final texte = await _prefs.getString(_cle);
    if (texte == null) return {};
    try {
      // Pas de `cast` : il ne vérifierait les valeurs que plus tard, hors du try.
      return Map<String, bool>.from(jsonDecode(texte) as Map);
    } on Object {
      // Données illisibles : on repart de zéro, aucune photo n'est touchée.
      return {};
    }
  }

  @override
  Future<void> ecrire(Map<String, bool> choix) =>
      _prefs.setString(_cle, jsonEncode(choix));

  Future<Object?> _lire(String cle) async {
    final texte = await _prefs.getString(cle);
    if (texte == null) return null;
    try {
      return jsonDecode(texte);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<Object?> lireHabitudes() => _lire(_cleHabitudes);

  @override
  Future<void> ecrireHabitudes(Object habitudes) =>
      _prefs.setString(_cleHabitudes, jsonEncode(habitudes));

  @override
  Future<Object?> lireCorbeille() => _lire(_cleCorbeille);

  @override
  Future<void> ecrireCorbeille(Object corbeille) =>
      _prefs.setString(_cleCorbeille, jsonEncode(corbeille));

  @override
  Future<Object?> lireCodes() => _lire(_cleCodes);

  @override
  Future<void> ecrireCodes(Object codes) =>
      _prefs.setString(_cleCodes, jsonEncode(codes));

  // Dans des fichiers : les réglages du téléphone sont réécrits en entier à
  // chaque choix, et ceci peut peser plus d'un mégaoctet.
  Future<File> _fichier(String nom) async =>
      File('${(await getApplicationSupportDirectory()).path}/$_prefixe$nom');

  Future<Object?> _lireFichier(String nom) async {
    final fichier = await _fichier(nom);
    if (!await fichier.exists()) return null;
    try {
      return jsonDecode(await fichier.readAsString());
    } on FormatException {
      return null;
    }
  }

  /// Le nouveau fichier ne remplace l'ancien qu'une fois complet.
  Future<void> _ecrireFichier(String nom, Object contenu) async {
    final fichier = await _fichier(nom);
    final brouillon = File('${fichier.path}.tmp');
    await brouillon.writeAsString(jsonEncode(contenu), flush: true);
    await brouillon.rename(fichier.path);
  }

  @override
  Future<Object?> lireGouts() => _lireFichier('gouts_v1.json');

  @override
  Future<void> ecrireGouts(Object gouts) =>
      _ecrireFichier('gouts_v1.json', gouts);

  @override
  Future<Object?> lireRegards() => _lireFichier('regards_v1.json');

  @override
  Future<void> ecrireRegards(Object regards) =>
      _ecrireFichier('regards_v1.json', regards);

  @override
  Future<Object?> lireRangement() => _lireFichier('rangement_v1.json');

  @override
  Future<void> ecrireRangement(Object rangement) =>
      _ecrireFichier('rangement_v1.json', rangement);

  @override
  Future<bool?> lireReponse() => _prefs.getBool(_cleReponse);

  @override
  Future<void> ecrireReponse(bool oui) => _prefs.setBool(_cleReponse, oui);
}
