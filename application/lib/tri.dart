import 'dart:async';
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
    this.memoireEnPanne = false,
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

  /// Rien n'a été demandé au système, faute de pouvoir enregistrer.
  final bool memoireEnPanne;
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

  /// D'où viennent les dernières places, pour ne pas enchaîner trop de
  /// suggestions d'un paquet à l'autre.
  final _sources = <Source>[];

  final _choix = <String, bool>{}; // identifiant -> à supprimer
  final _photos = <String, Photo>{};
  final _historique = <Place>[];
  final _poids = <String, int>{};
  var _habitudes = Apprentissage();

  /// Photos mises à la corbeille par l'application et qui y sont encore.
  final _corbeille = <Photo>[];

  /// Photos de la corbeille introuvables en ce moment. Gardées à part et
  /// revérifiées à chaque démarrage : une carte SD retirée ou un accès réduit
  /// ne doivent pas les faire oublier.
  final _horsDeVue = <Photo>[];

  /// Quand chaque photo (par empreinte) est partie à la corbeille.
  final _parties = <String, DateTime>{};

  /// Android vide sa corbeille après 30 jours ; on oublie bien après.
  static const _oubli = Duration(days: 60);

  /// Demande en cours, écrite avant d'appeler le système. Si l'application est
  /// fermée entre-temps, le démarrage suivant regarde ce qui est parti.
  var _enCours = <Photo>[];

  /// Le dernier enregistrement a échoué, souvent faute de place.
  bool memoireEnPanne = false;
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
          candidates.values.map((p) => _aTrier(p, code: _codes[_cleCode(p)])),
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
    // Le mois ne contenait qu'une photo : on enchaîne sur le suivant, pour
    // toujours avoir une carte dessous.
    if (_paquet.length < 2) _completer();
    unawaited(_analyser());
  }

  static PhotoATrier _aTrier(Photo p, {bool? code}) => PhotoATrier(
    id: p.id,
    date: p.date,
    type: p.type,
    favori: p.favori,
    code: code,
  );

  // Codes QR et codes-barres.

  /// Captures analysées -> montre un code. Une capture absente d'ici n'est
  /// jamais suggérée.
  final _codes = <String, bool>{};

  /// Analyses en échec : pas suggérées, réessayées à la prochaine ouverture.
  final _analysesRatees = <String>{};
  bool _analyseEnCours = false;

  /// Captures sans code à garder d'avance : assez pour plusieurs paquets, sans
  /// analyser toute la galerie.
  static const analysesDAvance = 24;

  static String _cleCode(Photo p) => '${p.empreinte}|${p.modifiee}';

  Photo? _aAnalyser() {
    var pretes = 0;
    for (final p in _reste) {
      if (_passees.contains(p.id) ||
          _habitudes.etat(p.type) == EtatType.coupe ||
          !Apprentissage.suggestionPermise(
            _aTrier(p, code: false),
            _horloge(),
          )) {
        continue;
      }
      final cle = _cleCode(p);
      if (_analysesRatees.contains(cle)) continue;
      final code = _codes[cle];
      if (code == null) return p;
      if (!code && ++pretes >= analysesDAvance) return null;
    }
    return null;
  }

  /// Une capture à la fois, en arrière-plan.
  Future<void> _analyser() async {
    if (_analyseEnCours) return;
    _analyseEnCours = true;
    var nouvelles = 0;
    for (var p = _aAnalyser(); p != null; p = _aAnalyser()) {
      final cle = _cleCode(p);
      try {
        _codes[cle] = await galerie.contientUnCode(p);
        nouvelles++;
      } on Object catch (e) {
        debugPrint('Analyse impossible : $e');
        _analysesRatees.add(cle);
      }
    }
    _analyseEnCours = false;
    if (nouvelles == 0) return;
    try {
      await memoire.ecrireCodes({..._codes});
    } on Object catch (e) {
      // Sans danger : ces captures seront analysées de nouveau.
      debugPrint('Analyses non enregistrées : $e');
    }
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
      // Une écriture en cours pourrait finir après la lecture.
      await _ecriture;
      // La mémoire du téléphone n'est lue qu'à l'ouverture. Ensuite, les choix
      // en cours font foi : si le téléphone est plein, elle garde d'anciens
      // choix, et une photo gardée redeviendrait « à supprimer ».
      final enregistres = _memoireLue ? _choixAEcrire() : await memoire.lire();
      final corbeille = _memoireLue
          ? _corbeilleAEcrire()
          : await memoire.lireCorbeille();
      if (!_memoireLue) {
        _habitudes = Apprentissage.depuisJson(await memoire.lireHabitudes());
        if (await memoire.lireCodes() case final Map codes) {
          final connues = {for (final p in photos) _cleCode(p)};
          for (final e in codes.entries) {
            if (e case MapEntry(
              key: final String cle,
              value: final bool code,
            ) when connues.contains(cle)) {
              _codes[cle] = code;
            }
          }
        }
      }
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
      await _lireCorbeille(corbeille);
      _memoireLue = true;
      _reste = [
        for (final p in photos)
          if (!_choix.containsKey(p.id)) p,
      ];
      _paquet.clear();
      _historique.clear();
      _completer();
      _enregistrer();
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

  /// Compare ce qui avait été envoyé à la corbeille avec le téléphone.
  Future<void> _lireCorbeille(Object? json) async {
    final lues = <Photo>[];
    final idsLus = <String>{};
    final enCours = <String>{};
    if (json is Map) {
      if (json['liberes'] case final int octets) octetsLiberes = octets;
      for (final cle in ['photos', 'enCours']) {
        if (json[cle] case final List liste) {
          for (final entree in liste) {
            final photo = Photo.depuisJson(entree);
            if (photo == null || !idsLus.add(photo.id)) continue;
            lues.add(photo);
            if (cle == 'enCours') enCours.add(photo.empreinte);
            if (entree case {'octets': final int octets}) {
              _poids[photo.id] = octets;
            }
            _parties[photo.empreinte] = switch (entree) {
              {'partie': final int ms} => DateTime.fromMillisecondsSinceEpoch(
                ms,
              ),
              _ => _horloge(),
            };
          }
        }
      }
    }
    _corbeille.clear();
    _horsDeVue.clear();
    final lieux = await _lieux(lues);
    for (final photo in lues) {
      // Un ancien « à supprimer » ne doit pas survivre au passage par la
      // corbeille.
      _choix.remove(photo.id);
      _ailleurs.remove(photo.empreinte);
      switch (lieux[photo]!) {
        case Lieu.corbeille || Lieu.inconnu:
          _corbeille.add(photo);
        case Lieu.galerie || Lieu.changee:
          // Revenue dans la galerie : elle a été reprise, donc gardée. Si la
          // demande avait été interrompue, impossible de savoir : à retrier.
          if (!enCours.contains(photo.empreinte) &&
              _photos.containsKey(photo.id)) {
            _choix[photo.id] = false;
          }
        case Lieu.absente:
          final depuis = _horloge().difference(_parties[photo.empreinte]!);
          if (depuis < _oubli) _horsDeVue.add(photo);
      }
    }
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
  /// qu'elle a quitté la galerie.
  Future<Bilan> supprimer(List<Photo> relues) async {
    if (occupe) return const Bilan(erreur: true);
    occupe = true;
    notifyListeners();
    final demandees = relues.where(aSupprimer).toList();
    var nombre = 0, octets = 0, introuvables = 0, incertaines = 0;
    var erreur = false, enPanne = false;
    try {
      final avant = await _lieux(demandees);
      final intactes = [
        for (final p in demandees)
          if (avant[p] == Lieu.galerie) p,
      ];
      introuvables = demandees.length - intactes.length;
      await _peserTout(intactes);
      for (var i = 0; i < intactes.length; i += tailleLot) {
        final lot = intactes.skip(i).take(tailleLot).toList();
        _enCours = lot;
        for (final p in lot) {
          _parties[p.empreinte] = _horloge();
        }
        if (!await _enregistrerMaintenant()) {
          _enCours = [];
          enPanne = true;
          break;
        }
        var ids = <String>{};
        try {
          ids = await galerie.mettreALaCorbeille(lot);
        } on Object catch (e) {
          debugPrint('Suppression interrompue : $e');
          erreur = true;
        }
        // Après une panne, seule la galerie dit ce qui est parti.
        final acceptees = erreur
            ? lot
            : lot.where((p) => ids.contains(p.id)).toList();
        final apres = await _lieux(acceptees);
        for (final photo in acceptees) {
          switch (apres[photo]!) {
            case Lieu.corbeille || Lieu.absente:
              nombre++;
              octets += _poids[photo.id] ?? 0;
              _choix.remove(photo.id);
              _corbeille.add(photo);
            case Lieu.inconnu:
              // Le système a accepté : on la suit comme partie, et le prochain
              // démarrage revérifiera.
              incertaines++;
              _choix.remove(photo.id);
              _corbeille.add(photo);
            case Lieu.galerie || Lieu.changee:
              // Toujours là : elle reste dans la liste.
              if (!erreur) incertaines++;
          }
        }
        _enCours = [];
        await _enregistrerMaintenant();
        if (ids.isEmpty) break; // refus : on n'insiste pas avec la suite
      }
    } on Object catch (e) {
      debugPrint('Suppression interrompue : $e');
      erreur = true;
    }
    // Une photo partie à la corbeille ne peut plus être « annulée » ici.
    if (nombre > 0 || incertaines > 0) _historique.clear();
    await _enregistrerMaintenant();
    occupe = false;
    notifyListeners();
    // Montre la version actuelle des photos qui ont changé.
    if (introuvables > 0) await _charger(galerie.acces);
    return Bilan(
      nombre: nombre,
      octets: octets,
      restees: demandees.length - nombre - introuvables - incertaines,
      introuvables: introuvables,
      incertaines: incertaines,
      erreur: erreur,
      memoireEnPanne: enPanne,
    );
  }

  /// Remet [photos] dans la galerie. Rend le nombre de photos retrouvées.
  Future<int> restaurer(
    List<Photo> photos,
  ) => _surLaCorbeille(photos, galerie.restaurer, {Lieu.galerie, Lieu.changee}, (
    photo,
  ) {
    // Une photo reprise est une photo gardée, et l'application en tient compte.
    _photos[photo.id] = photo;
    _choix[photo.id] = false;
    _habitudes.changer(photo.empreinte, supprimer: false);
  });

  /// IRRÉVERSIBLE. Efface les photos [vues] de la corbeille.
  Future<int> effacer(List<Photo> vues) => _surLaCorbeille(
    vues,
    galerie.effacer,
    {Lieu.absente},
    (photo) => octetsLiberes += _poids[photo.id] ?? 0,
  );

  Future<int> _surLaCorbeille(
    List<Photo> photos,
    Future<Set<String>> Function(List<Photo>) demander,
    Set<Lieu> attendus,
    void Function(Photo) appliquer,
  ) async {
    if (occupe) return 0;
    occupe = true;
    notifyListeners();
    var nombre = 0;
    try {
      final demandees = photos.where(_corbeille.toSet().contains).toList();
      for (var i = 0; i < demandees.length; i += tailleLot) {
        final lot = demandees.skip(i).take(tailleLot).toList();
        final ids = await demander(lot);
        if (ids.isEmpty) break;
        final lieux = await _lieux(
          lot.where((p) => ids.contains(p.id)).toList(),
        );
        final faites = {
          for (final e in lieux.entries)
            if (attendus.contains(e.value)) e.key,
        };
        _corbeille.removeWhere(faites.contains);
        faites.forEach(appliquer);
        nombre += faites.length;
        await _enregistrerMaintenant();
      }
    } on Object catch (e) {
      debugPrint('Corbeille : $e');
    }
    occupe = false;
    notifyListeners();
    return nombre;
  }

  /// Quelques vérifications à la fois. Une lecture ratée rend [Lieu.inconnu].
  Future<Map<Photo, Lieu>> _lieux(List<Photo> photos) async {
    Future<Lieu> lire(Photo p) async {
      try {
        return await galerie.lieu(p);
      } on Object catch (e) {
        debugPrint('Vérification impossible : $e');
        return Lieu.inconnu;
      }
    }

    return Map.fromIterables(photos, await _parGroupes(photos, lire));
  }

  /// Applique [lire] à toutes les [photos], quelques-unes à la fois : une par
  /// une serait lent, toutes ensemble noierait le système de demandes.
  static Future<List<T>> _parGroupes<T>(
    List<Photo> photos,
    Future<T> Function(Photo) lire,
  ) async => [
    for (var i = 0; i < photos.length; i += 16)
      ...await Future.wait(photos.skip(i).take(16).map(lire)),
  ];

  // Poids et mémoire.

  Future<void> _peser(Iterable<Photo> photos) async {
    if (await _peserTout(photos.toList())) notifyListeners();
  }

  Future<bool> _peserTout(List<Photo> photos) async {
    final inconnues = photos.where((p) => !_poids.containsKey(p.id)).toList();
    await _parGroupes(inconnues, (p) async {
      try {
        _poids[p.id] = await galerie.poids(p);
      } on Object catch (e) {
        debugPrint('Poids illisible : $e');
      }
    });
    return inconnues.isNotEmpty;
  }

  /// Vrai après la première lecture complète. Voir [_charger].
  bool _memoireLue = false;

  Map<String, bool> _choixAEcrire() => {
    ..._ailleurs,
    for (final c in _choix.entries) _photos[c.key]!.empreinte: c.value,
  };

  Map<String, Object> _corbeilleAEcrire() {
    Map<String, Object> entree(Photo p) => {
      ...p.versJson(),
      'octets': _poids[p.id] ?? 0,
      'partie': (_parties[p.empreinte] ?? _horloge()).millisecondsSinceEpoch,
    };
    return {
      'liberes': octetsLiberes,
      'photos': [
        for (final p in [..._corbeille, ..._horsDeVue]) entree(p),
      ],
      'enCours': [for (final p in _enCours) entree(p)],
    };
  }

  /// La fin de la dernière écriture demandée. N'échoue jamais : l'échec est
  /// signalé par [memoireEnPanne].
  Future<void> _ecriture = Future.value();
  bool _ecritureDemandee = false;

  /// Réessaie après un échec. Rend vrai si tout est enregistré.
  Future<bool> reessayer() => _enregistrerMaintenant();

  Future<bool> _enregistrerMaintenant() async {
    _enregistrer();
    await _ecriture;
    return !memoireEnPanne;
  }

  /// Une seule écriture à la fois ; les demandes rapprochées sont regroupées.
  ///
  /// L'état est relu au moment d'écrire, pas au moment de la demande : une
  /// écriture regroupée contient donc toujours le dernier choix.
  void _enregistrer() {
    if (_ecritureDemandee) return;
    _ecritureDemandee = true;
    _ecriture = _ecriture.then((_) async {
      _ecritureDemandee = false;
      final avant = memoireEnPanne;
      try {
        // La corbeille d'abord : au démarrage, elle l'emporte sur les choix.
        await memoire.ecrireCorbeille(_corbeilleAEcrire());
        await memoire.ecrire(_choixAEcrire());
        await memoire.ecrireHabitudes(_habitudes.versJson());
        memoireEnPanne = false;
      } on Object catch (e) {
        debugPrint('Choix non enregistrés : $e');
        memoireEnPanne = true;
      }
      if (avant != memoireEnPanne) notifyListeners();
    });
  }
}
