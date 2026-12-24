import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'apprentissage.dart';
import 'galerie.dart';
import 'memoire.dart';
import 'semblables.dart';

enum Etat { demarrage, accueil, refus, pret, erreur }

/// Ce qui s'est passé pour chaque photo d'une demande de suppression.
class Bilan {
  const Bilan({
    this.nombre = 0,
    this.octets = 0,
    this.restees = 0,
    this.introuvables = 0,
    this.incertaines = 0,
    this.dernieres = 0,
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

  /// Gardées, car les photos semblables qui devaient rester ont disparu.
  final int dernieres;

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

  /// Les photos de la galerie, par identifiant. Celles qui partent à la
  /// corbeille en sortent aussitôt : plus rien ne peut les proposer.
  final _photos = <String, Photo>{};
  final _historique = <List<Place>>[];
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

  Media get media => galerie.media;

  /// L'ordre de passage : photos de la plus récente à la plus ancienne, vidéos
  /// de la plus lourde à la plus légère.
  int _ordrePassage(Photo a, Photo b) {
    final date = b.date.compareTo(a.date);
    if (media == Media.photo) return date;
    final poids = (_poids[b.id] ?? 0).compareTo(_poids[a.id] ?? 0);
    return poids == 0 ? date : poids;
  }

  /// La personne a supprimé quelque chose jusqu'au bout, ou tout trié.
  bool get sessionReussie =>
      etat == Etat.pret &&
      (_corbeille.isNotEmpty ||
          octetsLiberes > 0 ||
          _choix.isNotEmpty && courante == null);

  Photo? get courante => _paquet.firstOrNull?.photo;
  Photo? get suivante => _paquet.length > 1 ? _paquet[1].photo : null;
  int get restantes => _paquet.length + _reste.length;
  bool get peutAnnuler => _historique.isNotEmpty && !occupe;
  bool aSupprimer(Photo p) => _choix[p.id] ?? false;

  /// La liste d'attente, dans l'ordre des choix.
  List<Photo> get liste => [
    for (final c in _choix.entries)
      if (c.value) ?_photos[c.key],
  ];

  /// Ce que l'on a choisi de garder et que l'on voit encore, dans l'ordre du
  /// tri.
  List<Photo> get gardees => [
    for (final c in _choix.entries)
      if (!c.value) ?_photos[c.key],
  ]..sort(_ordrePassage);

  /// Les prochaines à trier, pour un aperçu.
  List<Photo> prochaines(int n) =>
      _paquet.map((p) => p.photo).followedBy(_reste).take(n).toList();

  /// Vidéos que le lecteur n'a pas pu lire : la personne ne les a pas vues.
  /// Par empreinte, et gardé à la fermeture.
  final _illisibles = <String>{};
  bool illisible(Photo p) => _illisibles.contains(p.empreinte);
  void noterLecture(Photo p, {required bool reussie}) {
    final change = reussie
        ? _illisibles.remove(p.empreinte)
        : _illisibles.add(p.empreinte);
    if (!change) return;
    _enregistrer();
    notifyListeners();
  }

  /// Au moins une suppression a abouti. D'ici là, on prévient qu'un service de
  /// sauvegarde peut supprimer aussi sa copie.
  bool get dejaSupprime => _dejaSupprime;
  bool _dejaSupprime = false;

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
    _retenirMoments(_habitudes.choix.where((c) => c.type == type));
    _habitudes.oublier(type);
    _apresHabitudes();
  }

  /// Efface ce qui a été appris, pas les choix ni la corbeille. Restent aussi
  /// les moments des suppressions, sans rien qui désigne une photo : sinon une
  /// dernière copie pourrait être suggérée.
  void toutOublier() {
    if (occupe) return;
    _retenirMoments(_habitudes.choix);
    _habitudes.toutOublier();
    _codes.clear();
    _codesAEcrire = true;
    _apresHabitudes();
  }

  void _apresHabitudes() {
    // La photo affichée ne change pas ; les suivantes sont réordonnées.
    if (_paquet.length > 1) {
      _reste = [..._reste, for (final p in _paquet.skip(1)) p.photo]
        ..sort(_ordrePassage);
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
    _groupeDe = null;
    if (_paquet.length > 1 || _reste.isEmpty) return;
    if (media == Media.video) return _completerVideos();
    final premiere = _reste.where((p) => !_passees.contains(p.id)).firstOrNull;
    final candidates = {
      for (final p in _reste)
        if (premiere == null ||
            !_passees.contains(p.id) &&
                p.date.year == premiere.date.year &&
                p.date.month == premiere.date.month)
          p.id: p,
    };
    _noterMoments();
    final places = _habitudes
        .composer(
          candidates.values.map(
            (p) => _aTrier(
              p,
              code: _codes[p.version],
              // Coûteux dans une rafale, et utile aux seules suggestions.
              semblable: p.type.suggerable ? _semblable(p) : null,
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
    // Le mois ne contenait qu'une photo : on enchaîne sur le suivant, pour
    // toujours avoir une carte dessous.
    if (_paquet.length < 2) _completer();
    unawaited(_analyser());
  }

  /// Les plus lourdes d'abord, sans hasard ni suggestion. Celles que l'on a
  /// passées reviennent à la fin.
  void _completerVideos() {
    while (_paquet.length < 2 && _reste.isNotEmpty) {
      final video =
          _reste.where((p) => !_passees.contains(p.id)).firstOrNull ??
          _reste.first;
      _reste.remove(video);
      _paquet.add((photo: video, source: Source.recente));
    }
  }

  static PhotoATrier _aTrier(
    Photo p, {
    required bool? code,
    required bool? semblable,
  }) => PhotoATrier(
    id: p.id,
    date: p.date,
    type: p.type,
    favori: p.favori,
    code: code,
    semblable: semblable,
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

  /// Ce qu'il reste à analyser de plus utile, ou nul.
  Future<void> Function()? _aAnalyser() {
    // D'abord les photos qui vont être montrées, pour les grouper à temps.
    for (final place in _paquet) {
      final manque = _sansSignature(
        place.photo,
        _voisines(place.photo).where(_aVoir),
      );
      if (manque != null) return () => _signer(manque);
    }
    final suggerables = {
      for (final t in TypePhoto.values)
        if (_habitudes.etat(t) != EtatType.coupe) t,
    };
    if (suggerables.isEmpty) return null;
    var pretes = 0;
    for (final p in _reste) {
      if (!suggerables.contains(p.type) ||
          _passees.contains(p.id) ||
          !Apprentissage.suggestionPermise(
            _aTrier(p, code: false, semblable: false),
            _horloge(),
          )) {
        continue;
      }
      final cle = p.version;
      if (_analysesRatees.contains(cle)) continue;
      final code = _codes[cle];
      if (code == null) return () => _lireCode(p);
      if (code || _voisineSupprimee(p) || _tropDeVoisines.contains(p.id)) {
        continue;
      }
      final manque = _sansSignature(p, _voisines(p));
      if (manque != null) return () => _signer(manque);
      if (_semblable(p) == false && ++pretes >= analysesDAvance) return null;
    }
    return null;
  }

  Future<void> _lireCode(Photo p) async {
    try {
      _codes[p.version] = await galerie
          .contientUnCode(p)
          .timeout(_delaiAnalyse);
      _codesAEcrire = true;
    } on Object catch (e) {
      debugPrint('Analyse impossible : $e');
      _analysesRatees.add(p.version);
    }
  }

  /// Une seule analyse par photo, même demandée deux fois en même temps.
  Future<void> _signer(Photo p) =>
      _signaturesEnCours[p.version] ??= _lireImage(p).whenComplete(() {
        // Sans rendre le Future retiré : il s'attendrait lui-même.
        _signaturesEnCours.remove(p.version);
      });

  final _signaturesEnCours = <String, Future<void>>{};

  /// Une image qui ne répond pas ne doit pas bloquer les suivantes.
  static const _delaiAnalyse = Duration(seconds: 15);

  Future<void> _lireImage(Photo p) async {
    try {
      _signatures[p.version] = await galerie
          .signature(p)
          .timeout(_delaiAnalyse);
    } on Object catch (e) {
      debugPrint('Comparaison impossible : $e');
      _signatures[p.version] = null;
    }
  }

  bool _codesAEcrire = false;

  /// Une photo à la fois, en arrière-plan.
  Future<void> _analyser() async {
    if (_analyseEnCours) return;
    _analyseEnCours = true;
    for (var tache = _aAnalyser(); tache != null; tache = _aAnalyser()) {
      await tache();
    }
    // Les plus anciens résumés s'en vont ; au besoin, ils seront recalculés.
    while (_signatures.length > signaturesMax) {
      _signatures.remove(_signatures.keys.first);
    }
    _analyseEnCours = false;
    if (!_codesAEcrire) return;
    _codesAEcrire = false;
    try {
      await memoire.ecrireCodes({..._codes});
    } on Object catch (e) {
      // Sans danger : ces captures seront analysées de nouveau.
      debugPrint('Analyses non enregistrées : $e');
    }
  }

  // Photos disparues.

  /// Durée pendant laquelle un choix sur une photo disparue reste identifiable :
  /// assez pour remettre une carte SD, ou retrouver un accès réduit.
  static const conservation = Duration(days: 90);

  /// Photo que l'on ne voit plus (empreinte) -> première ouverture sans elle.
  final _disparues = <String, DateTime>{};

  void _oublierDisparues() {
    // Avec un accès partiel, une photo invisible n'a pas disparu.
    if (partiel) return;
    final connues = {
      for (final p in [..._photos.values, ..._corbeille, ..._horsDeVue])
        p.empreinte,
    };
    final suivies = {
      ..._ailleurs.keys,
      ..._copies.keys,
      ..._illisibles,
      for (final c in _habitudes.choix) c.id,
    }.where((e) => e.contains('|') && !connues.contains(e)).toSet();
    _disparues.removeWhere((e, _) => !suivies.contains(e));
    final maintenant = _horloge();
    for (final e in suivies) {
      _disparues.putIfAbsent(e, () => maintenant);
    }
    final anciennes = {
      for (final e in _disparues.entries)
        if (maintenant.difference(e.value) >= conservation) e.key,
    };
    _retenirMoments(_habitudes.choix.where((c) => anciennes.contains(c.id)));
    anciennes.forEach(_ailleurs.remove);
    anciennes.forEach(_disparues.remove);
    anciennes.forEach(_copies.remove);
    anciennes.forEach(_illisibles.remove);
    _habitudes.anonymiser(anciennes);
  }

  /// Moments des suppressions que plus rien d'autre ne rappelle : l'heure à
  /// deux minutes près, sans la photo.
  final _momentsRetenus = <int>{};

  void _retenirMoments(Iterable<Choix> choix) => _momentsRetenus.addAll([
    for (final c in choix)
      if (c.supprimer) ?_momentDe(c.id),
  ]);

  static int _moment(int ms) => ms ~/ ecartMaximal.inMilliseconds;

  /// Le moment d'une photo d'après son empreinte, ou nul.
  static int? _momentDe(String empreinte) => switch (empreinte.split('|')) {
    [_, final date, _] => switch (int.tryParse(date)) {
      final int ms => _moment(ms),
      null => null,
    },
    _ => null,
  };

  static List<int> _autour(int? moment) =>
      moment == null ? const [] : [moment - 1, moment, moment + 1];

  // Photos semblables.

  /// Toutes les photos chargées, par date, pour trouver vite les voisines.
  var _ordre = <Photo>[];
  final _rangs = <String, int>{};

  /// Nul : image illisible, donc jamais groupée ni suggérée.
  final _signatures = <String, Signature?>{};

  /// Environ 2 Ko par résumé.
  static const signaturesMax = 2500;

  @visibleForTesting
  int get signaturesGardees => _signatures.length;

  /// Photos que la personne a préféré voir une par une.
  final _separees = <String>{};

  /// Copie à supprimer -> son groupe (empreintes), quand au moins une photo du
  /// groupe a été gardée. Revérifié juste avant la suppression.
  final _copies = <String, List<String>>{};

  /// Le groupe de la photo courante, fixé quand elle arrive : l'écran ne change
  /// pas sous le doigt si une analyse se termine.
  List<Photo>? _groupeDe;

  /// Les photos à juger ensemble, la courante en premier. Nul si elle est seule.
  List<Photo>? get groupe {
    final photo = courante;
    if (photo == null) return null;
    final groupe = _groupeDe ??= _separees.contains(photo.id)
        ? [photo]
        : formerGroupe(
            photo,
            _voisines(
              photo,
            ).where((p) => _aVoir(p) && !_separees.contains(p.id)),
            _proches,
          );
    return groupe.length > 1 ? groupe : null;
  }

  /// La plus nette du groupe, seulement si l'écart est clair. Une copie de plus
  /// faible définition n'est jamais conseillée.
  Photo? conseillee(List<Photo> groupe) {
    int points(Photo p) => p.largeur * p.hauteur;
    final maximum = groupe.map(points).reduce(max);
    double nettete(Photo p) => _signatures[p.version]?.nettete ?? 0;
    final pleines = [
      for (final p in groupe)
        if (points(p) >= .9 * maximum) p,
    ]..sort((a, b) => nettete(b).compareTo(nettete(a)));
    if (pleines.length > 1 && nettete(pleines[0]) < 1.2 * nettete(pleines[1])) {
      return null;
    }
    return pleines.first;
  }

  bool _aVoir(Photo p) =>
      _photos.containsKey(p.id) && !_choix.containsKey(p.id);

  /// Au-delà, on ne compare plus : des milliers de photos transférées d'un
  /// ancien téléphone peuvent avoir la même date.
  static const voisinesMax = 60;

  /// Même type, à moins de [ecartMaximal], déjà triées comprises. Les plus
  /// proches d'abord, [voisinesMax] au plus.
  Iterable<Photo> _voisines(Photo photo) =>
      _toutesVoisines(photo).take(voisinesMax);

  /// Photos ayant plus de [voisinesMax] voisines. Compté une fois, au
  /// chargement : le recompter à chaque choix figerait l'écran.
  final _tropDeVoisines = <String>{};

  void _compterVoisines() {
    _tropDeVoisines.clear();
    for (final type in TypePhoto.values) {
      final photos = [
        for (final p in _ordre)
          if (p.type == type) p,
      ];
      // Des plus récentes aux plus anciennes : la fenêtre ne fait qu'avancer.
      var debut = 0, fin = 0;
      for (final p in photos) {
        while (photos[debut].date.difference(p.date) > ecartMaximal) {
          debut++;
        }
        while (fin < photos.length &&
            p.date.difference(photos[fin].date) <= ecartMaximal) {
          fin++;
        }
        if (fin - debut - 1 > voisinesMax) _tropDeVoisines.add(p.id);
      }
    }
  }

  Iterable<Photo> _toutesVoisines(Photo photo) sync* {
    final rang = _rangs[photo.id];
    if (rang == null) return;
    var sens = {1, -1};
    for (var pas = 1; sens.isNotEmpty; pas++) {
      final encore = <int>{};
      for (final s in sens) {
        final i = rang + s * pas;
        if (i < 0 || i >= _ordre.length) continue;
        final p = _ordre[i];
        if (p.date.difference(photo.date).abs() > ecartMaximal) continue;
        encore.add(s);
        if (p.type == photo.type) yield p;
      }
      sens = encore;
    }
  }

  bool _proches(Photo a, Photo b) {
    final sa = _signatures[a.version], sb = _signatures[b.version];
    return sa != null &&
        sb != null &&
        a.date.difference(b.date).abs() <= ecartMaximal &&
        sa.ressembleA(sb, strict: a.type == TypePhoto.capture);
  }

  /// La première photo à analyser pour comparer [photo] à ses [voisines].
  Photo? _sansSignature(Photo photo, Iterable<Photo> voisines) {
    if (voisines.isEmpty) return null;
    return [
      photo,
      ...voisines,
    ].where((p) => !_signatures.containsKey(p.version)).firstOrNull;
  }

  /// Une photo prise au même moment a déjà été supprimée ici, même il y a
  /// longtemps : celle-ci pourrait être la dernière copie.
  bool _voisineSupprimee(Photo photo) {
    final moment = _moment(photo.date.millisecondsSinceEpoch);
    return _autour(moment).any(_momentsSupprimes.contains);
  }

  /// Nul tant que toutes les comparaisons ne sont pas faites.
  bool? _semblable(Photo photo) {
    if (_voisineSupprimee(photo)) return true;
    if (_tropDeVoisines.contains(photo.id)) return null;
    final voisines = _voisines(photo).toList();
    if (voisines.isEmpty) return false;
    if (_signatures[photo.version] == null ||
        voisines.any((p) => _signatures[p.version] == null)) {
      return null;
    }
    return voisines.any((p) => _proches(photo, p));
  }

  final _momentsSupprimes = <int>{};

  void _noterMoments() {
    _momentsSupprimes
      ..clear()
      ..addAll(_momentsRetenus)
      ..addAll([
        for (final c in _habitudes.choix)
          if (c.supprimer) ?_momentDe(c.id),
        // Sans dépendre des habitudes, que l'on peut effacer.
        for (final p in [..._corbeille, ..._horsDeVue])
          _moment(p.date.millisecondsSinceEpoch),
      ]);
  }

  static const _attenteOuverture = Duration(seconds: 3);

  /// Compare la première photo à ses voisines avant de l'afficher, sans faire
  /// attendre longtemps.
  Future<void> _preparerLaPremiere() async {
    final photo = courante;
    if (photo == null) return;
    Future<void> comparer() async {
      final attente = Stopwatch()..start();
      while (attente.elapsed < _attenteOuverture) {
        final p = _sansSignature(photo, _voisines(photo).where(_aVoir));
        if (p == null) return;
        await _signer(p);
      }
    }

    await comparer().timeout(_attenteOuverture, onTimeout: () {});
  }

  /// Garde les photos [gardees] du groupe affiché, les autres vont dans la
  /// liste à vérifier. Rend faux si [vu] n'est plus le groupe à trier.
  bool choisirGroupe(List<Photo> vu, Set<String> gardees) {
    final groupe = this.groupe;
    if (occupe || groupe == null || !listEquals(vu, groupe)) return false;
    final places = [
      for (final p in groupe)
        _paquet.where((q) => q.photo.id == p.id).firstOrNull ??
            (photo: p, source: Source.recente),
    ];
    final ids = {for (final p in groupe) p.id};
    _paquet.removeWhere((p) => ids.contains(p.photo.id));
    _reste = [
      for (final p in _reste)
        if (!ids.contains(p.id)) p,
    ];
    for (final place in places) {
      final photo = place.photo;
      final supprimer = !gardees.contains(photo.id);
      _choix[photo.id] = supprimer;
      if (supprimer && gardees.isNotEmpty) {
        _copies[photo.empreinte] = [for (final p in groupe) p.empreinte];
      }
      if (photo.type.suggerable) {
        // Le choix entre des copies ne dit rien du type : jamais compté.
        _habitudes.noter(
          Choix(
            id: photo.empreinte,
            type: photo.type,
            supprimer: supprimer,
            enLot: true,
          ),
        );
      }
    }
    _historique.add(places);
    _completer();
    _enregistrer();
    notifyListeners();
    _peser([...groupe, ..._paquet.map((p) => p.photo)]);
    return true;
  }

  /// Montre une par une les photos du groupe affiché.
  void separer() {
    final groupe = this.groupe;
    if (occupe || groupe == null) return;
    _separees.addAll([for (final p in groupe) p.id]);
    _groupeDe = null;
    notifyListeners();
  }

  /// Parmi [lot], les photos gardées d'un groupe dont toutes les copies sont
  /// déjà parties : les supprimer ne laisserait plus rien.
  List<Photo> dernieresDeLeurGroupe(List<Photo> lot) {
    if (_copies.isEmpty) return const [];
    final parties = {
      for (final p in [..._corbeille, ..._horsDeVue]) p.empreinte,
    };
    final restantes = {
      for (final p in _photos.values)
        if (!aSupprimer(p) && !parties.contains(p.empreinte)) p.empreinte,
    };
    return [
      for (final p in lot)
        if (!_copies.containsKey(p.empreinte) &&
            _copies.values.any(
              (g) => g.contains(p.empreinte) && !g.any(restantes.contains),
            ))
          p,
    ];
  }

  /// Parmi [lot], à supprimer ou à effacer, les copies à garder car plus aucune photo de leur groupe ne
  /// resterait, par exemple si celle gardée a été effacée ailleurs.
  Future<Set<Photo>> _dernieresCopies(List<Photo> lot) async {
    final parEmpreinte = {for (final p in _photos.values) p.empreinte: p};
    final duLot = {for (final p in lot) p.empreinte};
    final autres = {
      for (final p in lot)
        for (final e in _copies[p.empreinte] ?? const <String>[])
          if (parEmpreinte[e] case final q?
              when !duLot.contains(e) && !aSupprimer(q))
            q,
    };
    final lieux = await _lieux(autres.toList());
    final presentes = {
      for (final e in lieux.entries)
        if (e.value == Lieu.galerie) e.key.empreinte,
    };
    int points(Photo p) => p.largeur * p.hauteur;
    // La meilleure définition d'abord : c'est elle qui sera gardée.
    final ordre = [...lot]..sort((a, b) => points(b).compareTo(points(a)));
    final retenues = copiesARetenir(
      [for (final p in ordre) p.empreinte],
      _copies,
      presentes.contains,
    );
    return {
      for (final p in lot)
        if (retenues.contains(p.empreinte)) p,
    };
  }

  // Accès et chargement.

  /// [effacerApercus] : faux si un autre tri vient de le faire, car des images
  /// peuvent déjà être en cours de lecture.
  Future<void> demarrer({bool effacerApercus = true}) async {
    // Avant tout affichage : des photos ont pu disparaître depuis la dernière
    // fois, par exemple quand Android a vidé sa corbeille.
    if (effacerApercus) await _oublierApercus();
    await _charger(galerie.acces, siRefus: Etat.accueil);
  }

  /// Un échec ou une lenteur ne doit bloquer ni l'ouverture ni le bilan.
  Future<void> _oublierApercus() async {
    try {
      await galerie.oublierApercus().timeout(const Duration(seconds: 3));
    } on Object catch (e) {
      debugPrint('Aperçus non effacés : $e');
    }
  }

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
        await _lireLiberes();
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
          final connues = {for (final p in photos) p.version};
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
      // Les vidéos ne sont pas comparées entre elles.
      _ordre = media == Media.photo ? photos : [];
      _rangs
        ..clear()
        ..addEntries([for (final (i, p) in photos.indexed) MapEntry(p.id, i)]);
      _compterVoisines();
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
      _oublierDisparues();
      _reste = [
        for (final p in photos)
          if (_aVoir(p)) p,
      ];
      if (media == Media.video) {
        await _peserLesVideos(photos);
      }
      _paquet.clear();
      _historique.clear();
      _completer();
      _enregistrer();
      await _preparerLaPremiere();
      _groupeDe = null;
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

  /// Sans accès, le total de la place libérée reste juste.
  Future<void> _lireLiberes() async {
    if (_memoireLue) return;
    try {
      if (await memoire.lireCorbeille() case {'liberes': final int octets}) {
        octetsLiberes = octets;
      }
    } on Object catch (e) {
      debugPrint('Total illisible : $e');
    }
  }

  /// Compare ce qui avait été envoyé à la corbeille avec le téléphone.
  Future<void> _lireCorbeille(Object? json) async {
    _disparues.clear();
    if (json case {'disparues': final Map disparues}) {
      for (final e in disparues.entries) {
        if (e case MapEntry(key: final String photo, value: final int ms)) {
          _disparues[photo] = DateTime.fromMillisecondsSinceEpoch(ms);
        }
      }
    }
    _illisibles.clear();
    if (json case {'illisibles': final List illisibles}) {
      _illisibles.addAll(illisibles.whereType<String>());
    }
    _momentsRetenus.clear();
    if (json case {'moments': final List moments}) {
      _momentsRetenus.addAll(moments.whereType<int>());
    }
    _copies.clear();
    if (json case {'copies': final Map copies}) {
      for (final e in copies.entries) {
        if (e case MapEntry(
          key: final String copie,
          value: final List groupe,
        )) {
          _copies[copie] = groupe.whereType<String>().toList();
        }
      }
    }
    final lues = <Photo>[];
    final idsLus = <String>{};
    final enCours = <String>{};
    if (json is Map) {
      if (json['liberes'] case final int octets) octetsLiberes = octets;
      _dejaSupprime = json['dejaSupprime'] == true;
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
          // Dans le doute, elle n'est pas aussi proposée au tri.
          if (_photos[photo.id]?.empreinte == photo.empreinte) {
            _photos.remove(photo.id);
          }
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
    _historique.add([place]);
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
    _reste = [..._reste, place.photo]..sort(_ordrePassage);
    _historique.add([place]);
    _completer();
    notifyListeners();
    _peser(_paquet.map((p) => p.photo));
  }

  void annuler() {
    if (!peutAnnuler) return;
    for (final place in _historique.removeLast().reversed) {
      final photo = place.photo;
      _choix.remove(photo.id);
      _copies.remove(photo.empreinte);
      _passees.remove(photo.id);
      _habitudes.annuler(photo.empreinte);
      _reste.removeWhere((p) => p.id == photo.id);
      _paquet
        ..removeWhere((p) => p.photo.id == photo.id)
        ..insert(0, place);
    }
    _groupeDe = null;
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
    var erreur = false, enPanne = false, dernieres = 0;
    try {
      for (var i = 0; i < demandees.length; i += tailleLot) {
        // Chaque lot est relu juste avant sa demande : la confirmation du lot
        // précédent a pu durer, et une photo changer entre-temps.
        final prevues = demandees.skip(i).take(tailleLot).toList();
        // Un poids qui tarde manquera au total, sans retenir la demande.
        await _peserTout(
          prevues,
        ).timeout(_attentePoids, onTimeout: () => false);
        final avant = await _lieux(prevues);
        final lot = [
          for (final p in prevues)
            if (avant[p] == Lieu.galerie) p,
        ];
        introuvables += prevues.length - lot.length;
        final retenues = await _dernieresCopies(lot);
        dernieres += retenues.length;
        for (final p in retenues) {
          lot.remove(p);
          _choix[p.id] = false;
          _copies.remove(p.empreinte);
          _habitudes.changer(p.empreinte, supprimer: false);
        }
        if (lot.isEmpty) continue;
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
              _photos.remove(photo.id);
              _corbeille.add(photo);
            case Lieu.inconnu:
              // Le système a accepté : on la suit comme partie, et le prochain
              // démarrage revérifiera.
              incertaines++;
              _choix.remove(photo.id);
              _photos.remove(photo.id);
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
    if (nombre > 0 || incertaines > 0) {
      _historique.clear();
      _dejaSupprime = true;
    }
    await _enregistrerMaintenant();
    occupe = false;
    notifyListeners();
    // Montre la version actuelle des photos qui ont changé.
    if (introuvables > 0) await _charger(galerie.acces);
    return Bilan(
      nombre: nombre,
      octets: octets,
      restees:
          demandees.length - nombre - introuvables - incertaines - dernieres,
      dernieres: dernieres,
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
    _copies.remove(photo.empreinte);
    _habitudes.changer(photo.empreinte, supprimer: false);
  });

  /// IRRÉVERSIBLE. Efface les photos [vues] de la corbeille.
  ///
  /// Une copie dont la photo gardée a disparu de la galerie est laissée de côté
  /// et rendue dans `dernieres`. [memeLesDernieres] : la personne l'a confirmé.
  Future<({int nombre, List<Photo> dernieres})> effacer(
    List<Photo> vues, {
    bool memeLesDernieres = false,
  }) async {
    final dernieres = <Photo>[];
    final nombre = await _surLaCorbeille(
      vues,
      (lot) async {
        if (memeLesDernieres) return galerie.effacer(lot);
        final retenues = await _dernieresCopies(lot);
        dernieres.addAll(retenues);
        final reste = [
          for (final p in lot)
            if (!retenues.contains(p)) p,
        ];
        return reste.isEmpty ? null : galerie.effacer(reste);
      },
      {Lieu.absente},
      (photo) {
        octetsLiberes += _poids[photo.id] ?? 0;
        if (photo.type.suggerable) {
          _momentsRetenus.add(_moment(photo.date.millisecondsSinceEpoch));
        }
      },
    );
    if (nombre > 0) await _oublierApercus();
    return (nombre: nombre, dernieres: dernieres);
  }

  Future<int> _surLaCorbeille(
    List<Photo> photos,
    Future<Set<String>?> Function(List<Photo>) demander,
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
        if (ids == null) continue; // rien à demander pour ce lot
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

  static const _attentePoids = Duration(seconds: 2);

  /// Les poids décident de l'ordre. Relus à chaque chargement, car une vidéo a
  /// pu être raccourcie. La première vidéo n'attend pas longtemps : si le
  /// téléphone est lent, les suivantes sont rangées quand tout est pesé.
  Future<void> _peserLesVideos(List<Photo> videos) async {
    for (final p in videos) {
      _poids.remove(p.id);
    }
    final connus = await galerie.tousLesPoids();
    for (final p in videos) {
      if (connus[p.id] case final octets?) _poids[p.id] = octets;
    }
    var aTemps = true;
    final pesee = _peserTout(videos);
    await pesee.timeout(_attentePoids, onTimeout: () => aTemps = false);
    _reste.sort(_ordrePassage);
    if (aTemps) return;
    unawaited(
      pesee.then((_) {
        // Les vidéos déjà à l'écran ne bougent pas.
        _reste.sort(_ordrePassage);
        notifyListeners();
      }),
    );
  }

  Future<bool> _peserTout(List<Photo> photos) async {
    final inconnues = photos.where((p) => !_poids.containsKey(p.id)).toList();
    await _parGroupes(inconnues, (p) async {
      try {
        _poids[p.id] = await galerie.poids(p).timeout(_delaiAnalyse);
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
    for (final c in _choix.entries) ?_photos[c.key]?.empreinte: c.value,
  };

  Map<String, Object> _corbeilleAEcrire() {
    Map<String, Object> entree(Photo p) => {
      ...p.versJson(),
      'octets': _poids[p.id] ?? 0,
      'partie': (_parties[p.empreinte] ?? _horloge()).millisecondsSinceEpoch,
    };
    return {
      'liberes': octetsLiberes,
      'dejaSupprime': _dejaSupprime,
      'photos': [
        for (final p in [..._corbeille, ..._horsDeVue]) entree(p),
      ],
      'enCours': [for (final p in _enCours) entree(p)],
      'disparues': {
        for (final e in _disparues.entries)
          e.key: e.value.millisecondsSinceEpoch,
      },
      'moments': [..._momentsRetenus],
      'illisibles': [..._illisibles],
      'copies': {..._copies},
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
