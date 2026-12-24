import 'dart:convert';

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
}

class MemoireTelephone implements Memoire {
  static const _cle = 'choix_v1';
  static const _cleHabitudes = 'habitudes_v1';
  static const _cleCorbeille = 'corbeille_v1';
  static const _cleCodes = 'codes_v1';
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
}
