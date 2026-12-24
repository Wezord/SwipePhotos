import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Garde les choix entre deux ouvertures : empreinte de la photo -> à supprimer.
///
/// Suffisant pour le prototype. L'architecture prévoit une base SQLite.
abstract class Memoire {
  Future<Map<String, bool>> lire();
  Future<void> ecrire(Map<String, bool> choix);
}

class MemoireTelephone implements Memoire {
  static const _cle = 'choix_v1';
  final _prefs = SharedPreferencesAsync();

  @override
  Future<Map<String, bool>> lire() async {
    final texte = await _prefs.getString(_cle);
    if (texte == null) return {};
    try {
      return (jsonDecode(texte) as Map<String, dynamic>).cast<String, bool>();
    } on Object {
      // Données illisibles : on repart de zéro, aucune photo n'est touchée.
      return {};
    }
  }

  @override
  Future<void> ecrire(Map<String, bool> choix) =>
      _prefs.setString(_cle, jsonEncode(choix));
}
