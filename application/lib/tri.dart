import 'dart:math';

import 'package:flutter/foundation.dart';

import 'apprentissage.dart';
import 'galerie.dart';
import 'memoire.dart';

enum Etat { demarrage, accueil, refus, pret, erreur }

/// Ce qui s'est passé pour chaque photo d'une demande de suppression.
class Bilan {
  const Bilan({
    this.nombre = 0,
    this.octets = 0,
    this.restees = 0,
    this.introuvables = 0,
    this.incertaines = 0,
    this.erreur = false,
  });

  /// Mises à la corbeille, vérifié dans la galerie.
  final int nombre;
  final int octets;

  /// Refusées dans la confirmation du système, ou demande en échec.
  final int restees;

  /// Absentes, illisibles ou modifiées : jamais demandées au système.
  final int introuvables;

  /// Acceptées par le système, mais sans pouvoir vérifier ensuite.
  final int incertaines;

  final bool erreur;
}

/// Une photo du paquet et la raison de sa place.
typedef Place = ({Photo photo, Source source});

/// Tout l'état du tri. Aucune photo ne quitte la galerie hors de [supprimer],
/// qui passe par la confirmation du système.
class Tri extends ChangeNotifier {
  Tri(
    this.galerie,
    this.memoire, {
    Random? hasard,
    DateTime Function()? horloge,
  }) : _hasard = hasard ?? Random(),
       _horloge = horloge ?? DateTime.now;

  final Galerie galerie;
  final Memoire memoire;
  final Random _hasard;
  final DateTime Function() _horloge;

  /// Taille maximale d'une demande au système. À confirmer sur un vrai téléphone.
  static const tailleLot = 500;

  Etat etat = Etat.demarrage;
  bool partiel = false;

  /// Chargement ou suppression en cours : tout choix est ignoré.
  bool occupe = false;

  /// Les prochaines photos, déjà ordonnées.
  final _paquet = <Place>[];

  /// Les autres photos à voir, de la plus récente à la plus ancienne.
  var _reste = <Photo>[];

  /// Identifiants des photos passées, qui reviennent après toutes les autres.
  final _passees = <String>{};
  final _sources = <Source>[];

  final _choix = <String, bool>{}; // identifiant -> à supprimer
  final _photos = <String, Photo>{};
  final _historique = <Place>[];
  final _poids = <String, int>{};
  var _habitudes = Apprentissage();

  /// Photos mises à la corbeille par l'application et qui y sont encore.
  final _corbeille = <Photo>[];
  List<Photo> get corbeille => List.unmodifiable(_corbeille);

  /// Place rendue par des suppressions définitives confirmées.
  int octetsLiberes = 0;

  /// Choix sur des photos que l'on ne voit pas en ce moment (accès partiel,
  /// carte SD retirée). Réécrits tels quels pour ne pas les perdre.
  final _ailleurs = <String, bool>{};

  Photo? get courante => _paquet.firstOrNull?.photo;
  Photo? get suivante => _paquet.length > 1 ? _paquet[1].photo : null;
  int get restantes => _paquet.length + _reste.length;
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

  // Suggestions.

  /// La raison de suggérer la photo courante, ou nul. Une photo tirée au hasard
  /// n'en a jamais, pour que la mesure de l'apprentissage reste juste.
  Comptage? get suggestion {
    final place = _paquet.firstOrNull;
    if (place == null || place.source != Source.suggestion) return null;
    final type = place.photo.type;
    return _habitudes.etat(type) == EtatType.actif
        ? _habitudes.comptage(type)
        : null;
  }

  TypePhoto? get question => _habitudes.question;
  Comptage comptage(TypePhoto type) => _habitudes.comptage(type);
  EtatType etatType(TypePhoto type) => _habitudes.etat(type);

  void repondre(TypePhoto type, Reponse reponse) {
    _habitudes.repondre(type, reponse);
    _apresHabitudes();
  }

  void oublier(TypePhoto type) {
    _habitudes.oublier(type);
    _apresHabitudes();
  }

  void _apresHabitudes() {
    // La photo affichée ne change pas ; les suivantes sont réordonnées.
    if (_paquet.length > 1) {
      _reste = [..._reste, for (final p in _paquet.skip(1)) p.photo]
        ..sort((a, b) => b.date.compareTo(a.date));
      _paquet.length = 1;
    }
    _completer();
    _enregistrer();
    notifyListeners();
  }

  /// Prépare le paquet suivant quand il ne reste qu'une photo d'avance.
  ///
  /// Le tri avance mois par mois : récentes, hasard et suggestions viennent
  /// toutes du mois en cours.
  void _completer() {
    if (_paquet.length > 1 || _reste.isEmpty) return;
    final premiere = _reste.where((p) => !_passees.contains(p.id)).firstOrNull;
    final candidates = {
      for (final p in _reste)
        if (premiere == null ||
            !_passees.contains(p.id) &&
                p.date.year == premiere.date.year &&
                p.date.month == premiere.date.month)
          p.id: p,
    };
    final places = _habitudes
        .composer(
          candidates.values.map(
            (p) => PhotoATrier(
              id: p.id,
              date: p.date,
              type: p.type,
              favori: p.favori,
            ),
          ),
          hasard: _hasard,
          maintenant: _horloge(),
          precedentes: _sources,
        )
        .take(Apprentissage.taillePaquet)
        .toList();
    final prises = {for (final p in places) p.photo.id};
    _reste = [
      for (final p in _reste)
        if (!prises.contains(p.id)) p,
    ];
    for (final p in places) {
      _paquet.add((photo: candidates[p.photo.id]!, source: p.source));
      _sources.add(p.source);
    }
    if (_sources.length > 16) _sources.removeRange(0, _sources.length - 8);
    if (_paquet.length < 2) _completer();
  }

  // Accès et chargement.

  Future<void> demarrer() => _charger(galerie.acces, siRefus: Etat.accueil);

  Future<void> demanderAcces() => _charger(galerie.demanderAcces);

  /// Au retour des réglages, sans redemander.
  Future<void> verifierAcces() async {
    if (etat == Etat.refus) await _charger(galerie.acces);
  }

  Future<void> choisirPhotos() => _charger(() async {
    await galerie.choisirPhotos();
    return galerie.acces();
  });

  Future<void> _charger(
    Future<Acces> Function() lireAcces, {
    Etat siRefus = Etat.refus,
  }) async {
    if (occupe) return;
    occupe = true;
    notifyListeners();
    try {
      final acces = await lireAcces();
      if (acces == Acces.refuse) {
        etat = siRefus;
        return;
      }
      final photos = await galerie.photos();
      await _ecriture;
      final enregistres = await memoire.lire();
      _habitudes = Apprentissage.depuisJson(await memoire.lireHabitudes());
      await _lireCorbeille();
      partiel = acces == Acces.partiel;
      _photos
        ..clear()
        ..addEntries(photos.map((p) => MapEntry(p.id, p)));
      _choix.clear();
      _ailleurs.clear();
      final parEmpreinte = {for (final p in photos) p.empreinte: p};
      enregistres.forEach((empreinte, supprimer) {
        final photo = parEmpreinte[empreinte];
        if (photo == null) {
          _ailleurs[empreinte] = supprimer;
        } else {
          _choix[photo.id] = supprimer;
        }
      });
      _reste = [
        for (final p in photos)
          if (!_choix.containsKey(p.id)) p,
      ];
      _paquet.clear();
      _historique.clear();
      _completer();
      etat = Etat.pret;
      _peser([...liste, ..._paquet.map((p) => p.photo)]);
    } on Object catch (e) {
      debugPrint('Galerie illisible : $e');
      etat = Etat.erreur;
    } finally {
      occupe = false;
      notifyListeners();
    }
  }

  Future<void> _lireCorbeille() async {
    final json = await memoire.lireCorbeille();
    final lues = <Photo>[];
    if (json is Map) {
      if (json['liberes'] case final int octets) octetsLiberes = octets;
      if (json['photos'] case final List liste) {
        for (final entree in liste) {
          final photo = Photo.depuisJson(entree);
          if (photo == null) continue;
          lues.add(photo);
          if (entree case {'octets': final int octets}) {
            _poids[photo.id] = octets;
          }
        }
      }
    }
    // Le système vide sa corbeille tout seul, et l'utilisateur peut le faire.
    final presentes = await _filtrer(lues, galerie.dansLaCorbeille);
    _corbeille
      ..clear()
      ..addAll(presentes);
  }

  // Tri.

  /// Rend faux si [photo] n'est plus la photo à trier.
  bool choisir(Photo photo, {required bool supprimer}) {
    if (occupe || photo.id != courante?.id) return false;
    final place = _paquet.removeAt(0);
    _choix[photo.id] = supprimer;
    _historique.add(place);
    // Les autres types n'ont pas de suggestions : rien à retenir.
    if (photo.type.suggerable) {
      _habitudes.noter(
        Choix(
          id: photo.empreinte,
          type: photo.type,
          supprimer: supprimer,
          source: place.source,
        ),
      );
    }
    _completer();
    _enregistrer();
    notifyListeners();
    _peser([photo, ..._paquet.map((p) => p.photo)]);
    return true;
  }

  /// La photo revient à la fin et ne compte pas comme un choix.
  void passer() {
    if (restantes < 2 || occupe) return;
    final place = _paquet.removeAt(0);
    _passees.add(place.photo.id);
    _reste = [..._reste, place.photo]..sort((a, b) => b.date.compareTo(a.date));
    _historique.add(place);
    _completer();
    notifyListeners();
    _peser(_paquet.map((p) => p.photo));
  }

  void annuler() {
    if (!peutAnnuler) return;
    final place = _historique.removeLast();
    final photo = place.photo;
    _choix.remove(photo.id);
    _passees.remove(photo.id);
    _habitudes.annuler(photo.empreinte);
    _reste.removeWhere((p) => p.id == photo.id);
    _paquet
      ..removeWhere((p) => p.photo.id == photo.id)
      ..insert(0, place);
    _enregistrer();
    notifyListeners();
  }

  /// Dans la relecture : garder finalement, ou remettre dans la liste.
  void changer(Photo photo, {required bool supprimer}) {
    if (occupe || !_choix.containsKey(photo.id)) return;
    _choix[photo.id] = supprimer;
    _habitudes.changer(photo.empreinte, supprimer: supprimer);
    _enregistrer();
    notifyListeners();
  }

  // Suppression.

  /// Met à la corbeille du téléphone, après confirmation, celles des photos
  /// [relues] qui sont encore à supprimer.
  ///
  /// Une photo n'est comptée comme supprimée que si le système l'a acceptée ET
  /// qu'elle a disparu de la galerie.
  Future<Bilan> supprimer(List<Photo> relues) async {
    if (occupe) return const Bilan(erreur: true);
    occupe = true;
    notifyListeners();
    final demandees = relues.where(aSupprimer).toList();
    final parties = <Photo>[];
    var introuvables = 0, incertaines = 0;
    var erreur = false;
    try {
      final intactes = await _filtrer(demandees, galerie.intacte);
      introuvables = demandees.length - intactes.length;
      await _peserTout(intactes);
      for (var i = 0; i < intactes.length; i += tailleLot) {
        final lot = intactes.skip(i).take(tailleLot).toList();
        final ids = await galerie.mettreALaCorbeille(lot);
        if (ids.isEmpty) break; // refus : on n'insiste pas avec la suite
        final acceptees = lot.where((p) => ids.contains(p.id)).toList();
        final confirmees = await _filtrer(acceptees, galerie.partie);
        incertaines += acceptees.length - confirmees.length;
        for (final photo in confirmees) {
          parties.add(photo);
          _choix.remove(photo.id);
          _corbeille.add(photo);
        }
      }
    } on Object catch (e) {
      debugPrint('Suppression interrompue : $e');
      erreur = true;
    }
    // Une photo partie à la corbeille ne peut plus être « annulée » ici.
    if (parties.isNotEmpty || incertaines > 0) _historique.clear();
    occupe = false;
    _enregistrer();
    notifyListeners();
    return Bilan(
      nombre: parties.length,
      octets: poidsDe(parties),
      restees: demandees.length - parties.length - introuvables - incertaines,
      introuvables: introuvables,
      incertaines: incertaines,
      erreur: erreur,
    );
  }

  /// Remet [photos] dans la galerie. Rend le nombre de photos retrouvées.
  Future<int> restaurer(
    List<Photo> photos,
  ) => _surLaCorbeille(photos, galerie.restaurer, galerie.intacte, (photo) {
    // Une photo reprise est une photo gardée, et l'application en tient compte.
    _photos[photo.id] = photo;
    _choix[photo.id] = false;
    _habitudes.changer(photo.empreinte, supprimer: false);
  });

  /// IRRÉVERSIBLE. Efface les photos [vues] de la corbeille.
  Future<int> effacer(List<Photo> vues) => _surLaCorbeille(
    vues,
    galerie.effacer,
    (p) async => !await galerie.dansLaCorbeille(p) && await galerie.partie(p),
    (photo) => octetsLiberes += _poids[photo.id] ?? 0,
  );

  Future<int> _surLaCorbeille(
    List<Photo> photos,
    Future<Set<String>> Function(List<Photo>) demander,
    Future<bool> Function(Photo) verifier,
    void Function(Photo) appliquer,
  ) async {
    if (occupe) return 0;
    occupe = true;
    notifyListeners();
    var nombre = 0;
    try {
      final demandees = photos.where(_corbeille.contains).toList();
      for (var i = 0; i < demandees.length; i += tailleLot) {
        final lot = demandees.skip(i).take(tailleLot).toList();
        final ids = await demander(lot);
        if (ids.isEmpty) break;
        final faites = await _filtrer(
          lot.where((p) => ids.contains(p.id)).toList(),
          verifier,
        );
        for (final photo in faites) {
          _corbeille.remove(photo);
          appliquer(photo);
          nombre++;
        }
      }
    } on Object catch (e) {
      debugPrint('Corbeille : $e');
    }
    occupe = false;
    _enregistrer();
    notifyListeners();
    return nombre;
  }

  /// Quelques vérifications à la fois. Un échec compte comme un non.
  Future<List<Photo>> _filtrer(
    List<Photo> photos,
    Future<bool> Function(Photo) garder,
  ) async {
    Future<bool> sur(Photo p) async {
      try {
        return await garder(p);
      } on Object catch (e) {
        debugPrint('Vérification impossible : $e');
        return false;
      }
    }

    final retenues = <Photo>[];
    for (var i = 0; i < photos.length; i += 16) {
      final groupe = photos.skip(i).take(16).toList();
      final reponses = await Future.wait(groupe.map(sur));
      for (final (j, oui) in reponses.indexed) {
        if (oui) retenues.add(groupe[j]);
      }
    }
    return retenues;
  }

  // Poids et mémoire.

  Future<void> _peser(Iterable<Photo> photos) async {
    if (await _peserTout(photos.toList())) notifyListeners();
  }

  Future<bool> _peserTout(List<Photo> photos) async {
    final inconnues = photos.where((p) => !_poids.containsKey(p.id)).toList();
    for (final p in inconnues) {
      try {
        _poids[p.id] = await galerie.poids(p);
      } on Object catch (e) {
        debugPrint('Poids illisible : $e');
      }
    }
    return inconnues.isNotEmpty;
  }

  Future<void> _ecriture = Future.value();
  bool _ecritureDemandee = false;

  /// Une seule écriture à la fois ; les demandes rapprochées sont regroupées.
  void _enregistrer() {
    if (_ecritureDemandee) return;
    _ecritureDemandee = true;
    _ecriture = _ecriture.then((_) async {
      _ecritureDemandee = false;
      try {
        await memoire.ecrire({
          ..._ailleurs,
          for (final c in _choix.entries) _photos[c.key]!.empreinte: c.value,
        });
        await memoire.ecrireHabitudes(_habitudes.versJson());
        await memoire.ecrireCorbeille({
          'liberes': octetsLiberes,
          'photos': [
            for (final p in _corbeille)
              {...p.versJson(), 'octets': _poids[p.id] ?? 0},
          ],
        });
      } on Object catch (e) {
        debugPrint('Choix non enregistrés : $e');
      }
    });
  }
}
