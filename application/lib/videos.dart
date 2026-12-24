import 'package:flutter/foundation.dart';

import 'apparence.dart';
import 'tri.dart';

/// L'ajout des vidéos : proposé après une première session réussie, jamais
/// imposé. Un refus ne change rien aux photos.
class Videos extends ChangeNotifier {
  Videos(this.photos, this.tri) {
    photos.addListener(notifyListeners);
    tri.addListener(notifyListeners);
  }

  final Tri photos;

  /// Le tri des vidéos. Rien n'y est lu avant un accord.
  final Tri tri;

  bool _lue = false;
  bool? _reponse;

  /// Les vidéos sont ajoutées. L'accès du téléphone peut encore manquer.
  bool get ajoutees => _reponse == true;

  /// La question est à poser, une seule fois.
  bool get aProposer => _lue && _reponse == null && photos.sessionReussie;

  int get octetsLiberes => photos.octetsLiberes + tri.octetsLiberes;

  /// « Environ 3 Go libérés en tout, photos et vidéos ensemble ».
  String get totalLibere =>
      'Environ ${poids(octetsLiberes)} libérés en tout'
      '${photos.octetsLiberes > 0 && tri.octetsLiberes > 0 ? ', photos et vidéos ensemble' : ''}';

  Future<void> demarrer() async {
    try {
      _reponse = await tri.memoire.lireReponse();
    } on Object catch (e) {
      debugPrint('Réponse illisible : $e');
      return; // sans savoir, ne pas insister
    }
    _lue = true;
    notifyListeners();
    // Les aperçus viennent d'être effacés avec ceux des photos.
    if (ajoutees) await tri.demarrer(effacerApercus: false);
  }

  /// La personne a dit oui dans l'application ; le téléphone peut ensuite
  /// demander la sienne.
  Future<void> ajouter() async {
    await _repondre(true);
    await tri.demanderAcces();
  }

  Future<void> pasMaintenant() => _repondre(false);

  Future<void> _repondre(bool oui) async {
    _reponse = oui;
    notifyListeners();
    try {
      await tri.memoire.ecrireReponse(oui);
    } on Object catch (e) {
      // La question reviendra à la prochaine ouverture.
      debugPrint('Réponse non enregistrée : $e');
    }
  }

  @override
  void dispose() {
    photos.removeListener(notifyListeners);
    tri.removeListener(notifyListeners);
    super.dispose();
  }
}
