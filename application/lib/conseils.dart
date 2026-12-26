import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Une phrase montrée au bon moment du tri, une seule fois. Les noms sont
/// gardés sur le téléphone : ne pas les changer.
enum Conseil { liste, semblables, suggestion, ranger }

/// Les conseils déjà montrés.
class Conseils {
  Conseils({
    Future<List<String>?> Function()? lire,
    Future<void> Function(List<String> vus)? ecrire,
  }) : _lire = lire,
       _ecrire = ecrire;

  factory Conseils.telephone() {
    const cle = 'conseils_v1';
    final prefs = SharedPreferencesAsync();
    return Conseils(
      lire: () => prefs.getStringList(cle),
      ecrire: (vus) => prefs.setStringList(cle, vus),
    );
  }

  /// Plus aucun conseil à montrer.
  factory Conseils.vus() => Conseils().._vus.addAll(Conseil.values);

  final Future<List<String>?> Function()? _lire;
  final Future<void> Function(List<String> vus)? _ecrire;
  final _vus = <Conseil>{};

  /// À attendre avant le premier affichage. N'échoue jamais.
  Future<void> demarrer() async {
    try {
      final vus = await _lire?.call().timeout(const Duration(seconds: 2));
      _vus.addAll(Conseil.values.where((c) => vus?.contains(c.name) ?? false));
    } on Object catch (e) {
      debugPrint('Conseils illisibles : $e');
    }
  }

  bool vu(Conseil c) => _vus.contains(c);

  Future<void> noter(Conseil c) async {
    if (!_vus.add(c)) return;
    try {
      await _ecrire?.call([for (final v in _vus) v.name]);
    } on Object catch (e) {
      debugPrint('Conseils non enregistrés : $e');
    }
  }
}

class AccesConseils extends InheritedWidget {
  const AccesConseils(this.conseils, {super.key, required super.child});
  final Conseils conseils;

  static Conseils de(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AccesConseils>()!.conseils;

  @override
  bool updateShouldNotify(AccesConseils ancien) => ancien.conseils != conseils;
}
