import 'package:flutter/foundation.dart';

import 'galerie.dart';
import 'tri.dart';

/// Un dossier du téléphone où l'on peut ranger des photos.
class Dossier {
  const Dossier(this.chemin, {this.nombre = 0, this.derniere});

  /// « Pictures/Vacances/ »
  final String chemin;
  final int nombre;

  /// Sa photo la plus récente.
  final Photo? derniere;

  String get nom => nomDuChemin(chemin);

  static String nomDuChemin(String chemin) =>
      chemin.split('/').where((n) => n.isNotEmpty).lastOrNull ?? chemin;
}

/// Pourquoi un nom de dossier est refusé.
enum DefautNom { vide, signe, existe }

/// Ranger des photos dans un dossier, à côté du tri : rien n'est supprimé, rien
/// ne compte dans les habitudes, et rien ne bouge avant la confirmation du
/// téléphone.
class Rangement extends ChangeNotifier {
  Rangement(this.tri) {
    tri.addListener(notifyListeners);
  }

  final Tri tri;
  Galerie get galerie => tri.galerie;

  /// Chemin -> empreinte -> à déplacer. Dans l'ordre des choix, pour « Annuler ».
  final _choix = <String, Map<String, bool>>{};

  /// Déplacement en cours : tout choix est ignoré.
  bool occupe = false;
  bool _ferme = false;
  Future<void> _ecriture = Future.value();

  Future<void> demarrer() async {
    try {
      if (await tri.memoire.lireRangement() case final Map lus) {
        final visibles = {for (final p in tri.toutes) p.empreinte};
        for (final MapEntry(key: chemin, value: photos) in lus.entries) {
          if (chemin is! String || photos is! Map) continue;
          final choix = _choix[chemin] ??= {};
          for (final MapEntry(key: photo, value: deplacer) in photos.entries) {
            if (photo is! String || deplacer is! bool) continue;
            // Une photo partie du téléphone n'y laisse pas de trace. Avec un
            // accès partiel, elle est peut-être seulement cachée.
            if (tri.partiel || visibles.contains(photo)) {
              choix.putIfAbsent(photo, () => deplacer);
            }
          }
          if (choix.isEmpty) _choix.remove(chemin);
        }
      }
    } on Object catch (e) {
      debugPrint('Rangement illisible : $e');
    }
    if (!_ferme) notifyListeners();
  }

  @override
  void dispose() {
    _ferme = true;
    tri.removeListener(notifyListeners);
    super.dispose();
  }

  /// Android n'accepte des images que dans ces dossiers et ceux qu'ils
  /// contiennent : pas dans ceux de WhatsApp ou les téléchargements.
  static bool permis(String chemin) =>
      RegExp('^(DCIM|Pictures)/', caseSensitive: false).hasMatch(chemin);

  /// Ceux où l'on range déjà d'abord, puis du plus récemment rempli au plus
  /// ancien.
  List<Dossier> get dossiers {
    final nombres = <String, int>{};
    final dernieres = <String, Photo>{};
    for (final p in tri.toutes) {
      if (!permis(p.dossier)) continue;
      nombres[p.dossier] = (nombres[p.dossier] ?? 0) + 1;
      dernieres.putIfAbsent(p.dossier, () => p);
    }
    return [
      for (final chemin in {..._nouveaux, ...dernieres.keys, ..._choix.keys})
        Dossier(
          chemin,
          nombre: nombres[chemin] ?? 0,
          derniere: dernieres[chemin],
        ),
    ];
  }

  /// Créés dans cette session. Android ne les crée vraiment qu'avec leur
  /// première photo.
  final _nouveaux = <String>{};

  DefautNom? defaut(String nom) {
    final n = nom.trim();
    if (n.isEmpty) return DefautNom.vide;
    if (RegExp(r'[\\/:*?"<>|\x00-\x1f]|^\.|\.$').hasMatch(n)) {
      return DefautNom.signe;
    }
    final chemin = _cheminDe(n).toLowerCase();
    return dossiers.any((d) => d.chemin.toLowerCase() == chemin)
        ? DefautNom.existe
        : null;
  }

  static String _cheminDe(String nom) => 'Pictures/${nom.trim()}/';

  /// Rend le chemin du dossier [nom], à créer dans les images du téléphone.
  String creer(String nom) {
    final chemin = _cheminDe(nom);
    _nouveaux.add(chemin);
    notifyListeners();
    return chemin;
  }

  /// Une photo écartée ou à la corbeille n'est pas à ranger.
  Iterable<Photo> _candidates(String chemin) =>
      tri.toutes.where((p) => p.dossier != chemin && !tri.aSupprimer(p));

  List<Photo> aVoir(String chemin) {
    final choix = _choix[chemin] ?? const {};
    return [
      for (final p in _candidates(chemin))
        if (!choix.containsKey(p.empreinte)) p,
    ];
  }

  /// Les photos à déplacer dans [chemin], dans l'ordre de la galerie.
  List<Photo> liste(String chemin) {
    final choix = _choix[chemin] ?? const {};
    return [
      for (final p in _candidates(chemin))
        if (choix[p.empreinte] ?? false) p,
    ];
  }

  bool choisir(String chemin, Photo photo, {required bool deplacer}) {
    if (occupe) return false;
    (_choix[chemin] ??= {})
      ..remove(photo.empreinte) // la plus récente en dernier
      ..[photo.empreinte] = deplacer;
    _enregistrer();
    notifyListeners();
    return true;
  }

  /// Le dernier choix sur une photo encore à ranger.
  Photo? _derniere(String chemin) {
    final choix = _choix[chemin];
    if (choix == null || choix.isEmpty) return null;
    final photos = {for (final p in _candidates(chemin)) p.empreinte: p};
    for (final empreinte in choix.keys.toList().reversed) {
      if (photos[empreinte] case final photo?) return photo;
    }
    return null;
  }

  bool peutAnnuler(String chemin) => !occupe && _derniere(chemin) != null;

  /// Sans limite, même après une fermeture. Rend la photo qui revient.
  Photo? annuler(String chemin) {
    if (occupe) return null;
    final photo = _derniere(chemin);
    if (photo == null) return null;
    _choix[chemin]!.remove(photo.empreinte);
    _enregistrer();
    notifyListeners();
    return photo;
  }

  /// Déplace [photos] après la confirmation du téléphone. Rend celles qui sont
  /// vraiment dans le dossier ; les autres restent dans la liste.
  Future<List<Photo>> deplacer(String chemin, List<Photo> photos) async {
    if (occupe || tri.occupe) return const [];
    occupe = true;
    notifyListeners();
    final faites = <Photo>[];
    try {
      for (var i = 0; i < photos.length; i += Tri.tailleLot) {
        final lot = [
          for (final p in photos.skip(i).take(Tri.tailleLot))
            // Une seule entrée sans fichier ferait échouer toute la demande.
            if (await galerie.lieu(p) case Lieu.galerie || Lieu.changee) p,
        ];
        if (lot.isEmpty) continue;
        final ids = await galerie.deplacer(lot, chemin);
        if (ids.isEmpty) break;
        faites.addAll(lot.where((p) => ids.contains(p.id)));
      }
    } on Object catch (e) {
      debugPrint('Déplacement : $e');
    }
    if (faites.isNotEmpty) {
      for (final p in faites) {
        _choix[chemin]?.remove(p.empreinte);
      }
      _enregistrer();
      await tri.relire();
    }
    occupe = false;
    if (!_ferme) notifyListeners();
    return faites;
  }

  /// Les choix s'écrivent l'un après l'autre, le dernier état en dernier.
  void _enregistrer() {
    final etat = {
      for (final e in _choix.entries)
        if (e.value.isNotEmpty) e.key: {...e.value},
    };
    _ecriture = _ecriture.then((_) async {
      try {
        await tri.memoire.ecrireRangement(etat);
      } on Object catch (e) {
        debugPrint('Rangement non enregistré : $e');
      }
    });
  }
}
