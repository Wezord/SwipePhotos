import 'package:flutter/foundation.dart';

import 'galerie.dart';
import 'memoire.dart';

enum Etat { demarrage, accueil, refus, pret, erreur }

enum Resultat { supprime, partiel, refuse, rienASupprimer, erreur }

class Bilan {
  const Bilan(this.resultat, {this.nombre = 0, this.octets = 0});
  final Resultat resultat;
  final int nombre;
  final int octets;
}

/// Tout l'état du tri. Aucune photo ne quitte la galerie hors de
/// [supprimerLaListe], qui passe par la confirmation du système.
class Tri extends ChangeNotifier {
  Tri(this.galerie, this.memoire);

  final Galerie galerie;
  final Memoire memoire;

  /// Taille maximale d'une demande au système. À confirmer sur un vrai téléphone.
  static const tailleLot = 500;

  Etat etat = Etat.demarrage;
  bool partiel = false;
  bool occupe = false;

  List<Photo> _file = [];
  final _choix = <String, bool>{}; // identifiant -> à supprimer
  final _photos = <String, Photo>{};
  final _historique = <Photo>[];
  final _poids = <String, int>{};
  Future<void> _ecriture = Future.value();

  Photo? get courante => _file.firstOrNull;
  Photo? get suivante => _file.length > 1 ? _file[1] : null;
  int get restantes => _file.length;
  bool get peutAnnuler => _historique.isNotEmpty && !occupe;
  bool aSupprimer(Photo p) => _choix[p.id] ?? false;

  /// La liste d'attente, dans l'ordre des choix.
  List<Photo> get liste => [
        for (final c in _choix.entries)
          if (c.value) _photos[c.key]!,
      ];

  int? poidsConnu(Photo p) => _poids[p.id];
  int poidsDe(Iterable<Photo> photos) =>
      photos.fold(0, (somme, p) => somme + (_poids[p.id] ?? 0));

  Future<void> demarrer() async {
    try {
      final acces = await galerie.acces();
      if (acces == Acces.refuse) {
        _passerA(Etat.accueil);
      } else {
        await _charger(acces);
      }
    } on Object catch (e) {
      _echec(e);
    }
  }

  Future<void> demanderAcces() async {
    try {
      final acces = await galerie.demanderAcces();
      if (acces == Acces.refuse) {
        _passerA(Etat.refus);
      } else {
        await _charger(acces);
      }
    } on Object catch (e) {
      _echec(e);
    }
  }

  /// Au retour des réglages, sans redemander.
  Future<void> verifierAcces() async {
    if (etat != Etat.refus) return;
    try {
      final acces = await galerie.acces();
      if (acces != Acces.refuse) await _charger(acces);
    } on Object catch (e) {
      _echec(e);
    }
  }

  Future<void> choisirPhotos() async {
    try {
      await galerie.choisirPhotos();
      await _charger(await galerie.acces());
    } on Object catch (e) {
      _echec(e);
    }
  }

  Future<void> _charger(Acces acces) async {
    if (acces == Acces.refuse) return _passerA(Etat.refus);
    final photos = await galerie.photos();
    await _ecriture;
    final enregistres = await memoire.lire();
    partiel = acces == Acces.partiel;
    _photos
      ..clear()
      ..addEntries(photos.map((p) => MapEntry(p.id, p)));
    _choix.clear();
    // L'ordre enregistré est celui des choix.
    final parEmpreinte = {for (final p in photos) p.empreinte: p};
    enregistres.forEach((empreinte, supprimer) {
      final photo = parEmpreinte[empreinte];
      if (photo != null) _choix[photo.id] = supprimer;
    });
    _file = [
      for (final p in photos)
        if (!_choix.containsKey(p.id)) p,
    ];
    _historique.clear();
    _passerA(Etat.pret);
    _peser([...liste, ..._file.take(3)]);
  }

  void choisir({required bool supprimer}) {
    final photo = courante;
    if (photo == null || occupe) return;
    _file.removeAt(0);
    _choix[photo.id] = supprimer;
    _historique.add(photo);
    _enregistrer();
    notifyListeners();
    _peser([photo, ..._file.take(3)]);
  }

  /// La photo revient à la fin et ne compte pas comme un choix.
  void passer() {
    if (_file.length < 2 || occupe) return;
    final photo = _file.removeAt(0);
    _file.add(photo);
    _historique.add(photo);
    notifyListeners();
    _peser(_file.take(3));
  }

  void annuler() {
    if (!peutAnnuler) return;
    final photo = _historique.removeLast();
    _choix.remove(photo.id);
    _file
      ..removeWhere((p) => p.id == photo.id)
      ..insert(0, photo);
    _enregistrer();
    notifyListeners();
  }

  /// Dans la relecture : garder finalement, ou remettre dans la liste.
  void changer(Photo photo, {required bool supprimer}) {
    if (occupe || !_choix.containsKey(photo.id)) return;
    _choix[photo.id] = supprimer;
    _enregistrer();
    notifyListeners();
  }

  /// Met toute la liste à la corbeille du téléphone, après confirmation.
  ///
  /// Une photo n'est comptée comme supprimée que si le système l'a acceptée ET
  /// qu'elle a disparu de la galerie. Dans tous les autres cas elle reste en liste.
  Future<Bilan> supprimerLaListe() async {
    if (occupe) return const Bilan(Resultat.erreur);
    occupe = true;
    notifyListeners();
    final parties = <Photo>[];
    var refuse = false;
    try {
      final presentes = <Photo>[];
      for (final photo in liste) {
        if (await galerie.existe(photo)) {
          presentes.add(photo);
        } else {
          _choix.remove(photo.id); // effacée ailleurs entre-temps
        }
      }
      if (presentes.isEmpty) return const Bilan(Resultat.rienASupprimer);
      await _peserTout(presentes);
      for (var i = 0; i < presentes.length && !refuse; i += tailleLot) {
        final lot = presentes.skip(i).take(tailleLot).toList();
        final acceptees = await galerie.mettreALaCorbeille(lot);
        refuse = acceptees.isEmpty;
        for (final photo in lot) {
          if (acceptees.contains(photo.id) && !await galerie.existe(photo)) {
            parties.add(photo);
            _choix.remove(photo.id);
          }
        }
      }
      if (parties.isEmpty) {
        return Bilan(refuse ? Resultat.refuse : Resultat.erreur);
      }
      return Bilan(
        parties.length == presentes.length
            ? Resultat.supprime
            : Resultat.partiel,
        nombre: parties.length,
        octets: poidsDe(parties),
      );
    } on Object catch (e) {
      debugPrint('Suppression interrompue : $e');
      return parties.isEmpty
          ? const Bilan(Resultat.erreur)
          : Bilan(Resultat.partiel,
              nombre: parties.length, octets: poidsDe(parties));
    } finally {
      // Une photo partie à la corbeille ne peut plus être « annulée » ici.
      if (parties.isNotEmpty) _historique.clear();
      _historique.removeWhere(
        (p) => !_choix.containsKey(p.id) && !_file.any((f) => f.id == p.id),
      );
      occupe = false;
      _enregistrer();
      notifyListeners();
    }
  }

  Future<void> _peser(Iterable<Photo> photos) async {
    try {
      if (await _peserTout(photos.toList())) notifyListeners();
    } on Object catch (e) {
      debugPrint('Poids illisible : $e');
    }
  }

  Future<bool> _peserTout(List<Photo> photos) async {
    var nouveau = false;
    for (final p in photos) {
      if (_poids.containsKey(p.id)) continue;
      _poids[p.id] = await galerie.poids(p);
      nouveau = true;
    }
    return nouveau;
  }

  /// Écritures l'une après l'autre, pour que la dernière gagne toujours.
  void _enregistrer() {
    final copie = {
      for (final c in _choix.entries) _photos[c.key]!.empreinte: c.value,
    };
    _ecriture = _ecriture.then((_) => memoire.ecrire(copie)).catchError(
          (Object e) => debugPrint('Choix non enregistrés : $e'),
        );
  }

  void _passerA(Etat nouveau) {
    etat = nouveau;
    notifyListeners();
  }

  void _echec(Object e) {
    debugPrint('Galerie illisible : $e');
    _passerA(Etat.erreur);
  }
}
