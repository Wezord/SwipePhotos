import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'langues/textes.dart';

/// La langue choisie dans l'application. Nulle : celle du téléphone.
class Langue extends ChangeNotifier {
  Langue({
    Future<String?> Function()? lire,
    Future<void> Function(String? code)? ecrire,
  }) : _lire = lire,
       _ecrire = ecrire;

  /// Gardée sur le téléphone, à part des choix de tri.
  factory Langue.telephone() {
    const cle = 'langue_v1';
    final prefs = SharedPreferencesAsync();
    return Langue(
      lire: () => prefs.getString(cle),
      ecrire: (code) =>
          code == null ? prefs.remove(cle) : prefs.setString(cle, code),
    );
  }

  final Future<String?> Function()? _lire;
  final Future<void> Function(String? code)? _ecrire;

  String? _code;

  /// Le code de la langue choisie, ou nul.
  String? get code => _code;
  Locale? get locale => switch (_code) {
    final c? => Locale(c),
    null => null,
  };

  /// À attendre avant le premier affichage. N'échoue jamais.
  Future<void> demarrer() async {
    try {
      final code = await _lire?.call().timeout(const Duration(seconds: 2));
      // Une langue retirée de l'application : celle du téléphone.
      if (langues.any((l) => l.code == code)) _code = code;
    } on Object catch (e) {
      debugPrint('Langue illisible : $e');
    }
    notifyListeners();
  }

  Future<void> choisir(String? code) async {
    _code = code;
    notifyListeners();
    try {
      await _ecrire?.call(code);
    } on Object catch (e) {
      debugPrint('Langue non enregistrée : $e');
    }
  }
}

/// Rend le réglage accessible à toutes les pages.
class AccesLangue extends InheritedNotifier<Langue> {
  const AccesLangue(Langue langue, {super.key, required super.child})
    : super(notifier: langue);

  static Langue de(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AccesLangue>()!.notifier!;
}
