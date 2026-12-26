import 'package:flutter/widgets.dart';

/// Une annonce chargée.
abstract interface class Annonce {
  Widget get vue;
  void liberer();
}

/// La régie publicitaire. Aucune méthode n'accepte d'information : ce qui vient
/// de la galerie ou du tri ne peut pas lui être passé. Un test vérifie que les
/// fichiers de la publicité n'importent ni l'une ni l'autre.
abstract interface class Regie {
  /// Demande à la régie si un accord est nécessaire. Échoue sans réseau.
  Future<void> actualiser();

  /// Affiche la fenêtre d'accord, seulement si elle est nécessaire.
  Future<void> demanderAccord();

  /// Faux avant l'accord et après un refus.
  Future<bool> annoncesPermises();

  /// Vrai quand la fenêtre d'accord peut être rouverte.
  Future<bool> choixModifiable();
  Future<void> modifierChoix();

  /// Nulle si aucune annonce n'est disponible.
  Future<Annonce?> charger();
}

enum ChoixPublicite { ouvert, inutile, impossible }

/// Une seule annonce, sur l'écran de fin. Rien n'est contacté avant cet écran,
/// et aucun échec ne gêne le reste de l'application.
class Publicite {
  Publicite(this._regie);

  final Regie _regie;
  bool _aJour = false;

  Future<void> _actualiser() async {
    if (_aJour) return;
    await _regie.actualiser();
    _aJour = true;
  }

  /// [encoreLa] : l'écran de fin est-il toujours affiché ? Sinon, ni fenêtre ni
  /// annonce.
  Future<Annonce?> pourEcranDeFin(bool Function() encoreLa) async {
    try {
      // Sans réponse de la régie, ni fenêtre ni annonce.
      await _actualiser();
      if (!encoreLa()) return null;
      await _regie.demanderAccord();
      if (!await _regie.annoncesPermises() || !encoreLa()) return null;
      final annonce = await _regie.charger();
      if (encoreLa()) return annonce;
      annonce?.liberer();
    } on Object catch (e) {
      debugPrint('Pas d’annonce : $e');
    }
    return null;
  }

  Future<ChoixPublicite> modifierChoix() async {
    try {
      await _actualiser();
      if (!await _regie.choixModifiable()) return ChoixPublicite.inutile;
      await _regie.modifierChoix();
      return ChoixPublicite.ouvert;
    } on Object catch (e) {
      debugPrint('Choix de publicité : $e');
      return ChoixPublicite.impossible;
    }
  }
}

/// Google, dans la liste européenne des partenaires publicitaires.
const _google = 755;

/// L'accord enregistré par la fenêtre de Google suffit-il pour une annonce non
/// personnalisée ? Sinon, Google servirait une annonce « limitée » : l'écran
/// n'en demande pas, car un refus veut dire aucune annonce.
///
/// Conditions : https://support.google.com/admob/answer/9760862
bool accordSuffisant({
  required int? rgpd,
  required String buts,
  required String interets,
  required String partenaires,
  required String partenairesInterets,
}) {
  // Hors des pays où cet accord est exigé.
  if (rgpd != 1) return true;
  bool oui(String bits, int numero) =>
      bits.length >= numero && bits[numero - 1] == '1';
  return oui(buts, 1) &&
      oui(partenaires, _google) &&
      [2, 7, 9, 10].every(
        (but) =>
            oui(buts, but) ||
            oui(interets, but) && oui(partenairesInterets, _google),
      );
}

/// Rend la publicité accessible aux pages. Absente, il n'y en a pas.
class AccesPublicite extends InheritedWidget {
  const AccesPublicite(this.publicite, {super.key, required super.child});

  final Publicite? publicite;

  static Publicite? de(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AccesPublicite>()?.publicite;

  @override
  bool updateShouldNotify(AccesPublicite ancien) =>
      publicite != ancien.publicite;
}
