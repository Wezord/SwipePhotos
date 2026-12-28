import 'dart:math';

import 'gouts.dart';

// Le moteur de suggestions. Il ordonne et étiquette, il ne supprime rien et
// ne marque rien comme supprimé.

/// Pour ajouter un type : une valeur ici, et de quoi la reconnaître dans
/// [typeDepuisDossier] ou un autre signal. Le reste suit.
enum TypePhoto {
  capture(parComptage: true, ageMinimal: Duration(days: 30)),

  /// Toutes les autres : seule l'image dit si l'une ressemble à celles que la
  /// personne écarte. Voir [Gouts].
  autre(parComptage: false);

  const TypePhoto({required this.parComptage, this.ageMinimal = Duration.zero});

  /// Le type suffit à suggérer, sans regarder l'image.
  final bool parComptage;

  /// En dessous, jamais suggérée : une capture récente sert peut-être encore.
  final Duration ageMinimal;
}

const _dossiersCaptures = {
  'screenshot', 'screenshots', 'screen shot', 'screen shots', //
  'screencapture', 'screencaptures', 'screen capture', 'screen captures',
  "capture d'ecran", "captures d'ecran", 'captures ecran',
  'capturas de pantalla',
  'capturas de tela',
  'capturas de ecra',
  'captura de ecra',
  'bildschirmfotos', 'schermate', 'schermafbeeldingen',
  '截图', '截屏', '屏幕截图', '螢幕截圖', 'スクリーンショット', '스크린샷',
};

/// D'après le dossier Android, par exemple « Pictures/Screenshots/ ».
///
/// Seul le nom exact du dernier dossier compte : mieux vaut manquer une capture
/// que suggérer un album rangé à la main (« Screenshots/Recettes », « Captures »).
TypePhoto typeDepuisDossier(String? dossier) {
  final noms = (dossier ?? '').split('/').where((n) => n.trim().isNotEmpty);
  if (noms.isEmpty) return TypePhoto.autre;
  final nom = noms.last
      .toLowerCase()
      .replaceAll('’', "'")
      .replaceAll('é', 'e')
      .replaceAll('ã', 'a')
      .replaceAll(RegExp('[\u0300-\u036f]'), '')
      .replaceAll(RegExp(r'[\s_-]+'), ' ')
      .trim();
  return _dossiersCaptures.contains(nom) ? TypePhoto.capture : TypePhoto.autre;
}

/// Pourquoi une photo est à cette place dans le paquet.
enum Source { recente, hasard, suggestion }

/// Une photo pas encore triée, avec ce que l'on sait d'elle.
class PhotoATrier {
  const PhotoATrier({
    required this.id,
    required this.date,
    this.type = TypePhoto.autre,
    this.favori = false,
    this.visage,
    this.code,
    this.semblable,
    this.ressemblance,
    this.passee = false,
  });

  final String id;
  final DateTime date;
  final TypePhoto type;
  final bool favori;

  /// Nul tant que l'information n'est pas connue.
  final bool? visage;

  /// Vrai si elle montre un code QR ou un code-barres. Nul tant qu'elle n'a pas
  /// été analysée, et alors jamais suggérée : ce peut être un billet.
  final bool? code;

  /// Faux seulement si l'on est sûr qu'aucune autre photo ne lui ressemble. Une
  /// photo semblable se juge avec son groupe : suggérée seule, elle pourrait
  /// être la dernière copie.
  final bool? semblable;

  /// Présente si l'image ressemble à celles que la personne écarte.
  final Ressemblance? ressemblance;

  /// « Passer » : elle attend que toutes les autres aient été montrées.
  final bool passee;
}

class PhotoPlacee {
  const PhotoPlacee(this.photo, this.source, [this.raison]);

  final PhotoATrier photo;
  final Source source;

  /// Présente pour une suggestion seulement.
  final Raison? raison;
}

/// Un choix fait par la personne. « Passer » n'en est pas un.
class Choix {
  const Choix({
    required this.id,
    required this.type,
    required this.supprimer,
    this.source = Source.recente,
    this.enLot = false,
  });

  final String id;
  final TypePhoto type;
  final bool supprimer;
  final Source source;

  /// Validé avec d'autres d'un seul geste : gardé, mais jamais compté.
  final bool enLot;
}

/// « Vous supprimez [supprimees] captures d'écran sur [total]. »
class Comptage implements Raison {
  const Comptage({required this.gardees, required this.supprimees});

  final int gardees;
  final int supprimees;
  int get total => gardees + supprimees;
}

enum Reponse { aucune, oui, non }

enum EtatType {
  /// Pas assez de choix, ou pas de tendance nette.
  apprend,

  /// La question est à poser.
  aDemander,
  actif,

  /// Accepté, mais trop de photos gardées ou plus assez de preuves : reprend
  /// seul si l'habitude revient.
  enPause,

  /// Refusé.
  coupe,
}

class Apprentissage {
  Apprentissage([Gouts? gouts]) : gouts = gouts ?? Gouts();

  /// Ce que disent les images, pour les photos hors [TypePhoto.parComptage].
  /// Enregistré à part.
  final Gouts gouts;

  /// Nombre de choix spontanés avant de poser la question.
  static const choixMinimum = 8;

  /// Tendance nette : 80 % de supprimées, soit 7 sur 8 au premier essai.
  /// À 6 sur 8, une personne qui choisit à pile ou face passerait trop souvent.
  static const tendanceNette = 80;

  /// Pause si la moitié est gardée, sur les [fenetre] derniers choix ou sur
  /// tous. Une photo gardée ne suffit donc pas, et un changement d'habitude est
  /// vu vite même après des centaines de choix.
  static const pause = 50;
  static const fenetre = 8;

  static const taillePaquet = 8;
  static const hasardParPaquet = 2;
  static const suggestionsMax = 5;
  static const suggestionsAuDepart = 2;
  static const affileeMax = 3;

  final _choix = <String, Choix>{};
  final _reponses = <TypePhoto, Reponse>{};

  /// À conserver même après la suppression des photos : les comptages sont
  /// toujours recalculés à partir de cette liste.
  List<Choix> get choix => List.unmodifiable(_choix.values);

  void noter(Choix choix) => _choix[choix.id] = choix;

  void annuler(String id) {
    _choix.remove(id);
    gouts.annuler(id);
  }

  /// Repart de zéro pour ce type, réponse comprise.
  void oublier(TypePhoto type) {
    _choix.removeWhere((_, c) => c.type == type);
    if (!type.parComptage) gouts.toutOublier();
    _reponses.remove(type);
  }

  void toutOublier() {
    _choix.clear();
    gouts.toutOublier();
    _reponses.clear();
  }

  /// Efface l'identité des photos [ids] en gardant leur place dans l'ordre des
  /// choix : ni les comptages ni les derniers choix ne changent.
  void anonymiser(Set<String> ids) {
    gouts.anonymiser(ids);
    if (!ids.any(_choix.containsKey)) return;
    final anciens = [..._choix.values];
    _choix.clear();
    var numero = 0;
    for (final c in anciens) {
      final anonyme = c.id.startsWith(_anonyme) || ids.contains(c.id);
      final id = anonyme ? '$_anonyme${numero++}' : c.id;
      _choix[id] = Choix(
        id: id,
        type: c.type,
        supprimer: c.supprimer,
        source: c.source,
        enLot: c.enLot,
      );
    }
  }

  static const _anonyme = 'oubliee-';

  /// Changement d'avis en relecture. Un choix fait en lot reste non compté.
  void changer(String id, {required bool supprimer}) {
    gouts.changer(id, supprimer: supprimer);
    final ancien = _choix[id];
    if (ancien == null) return;
    _choix[id] = Choix(
      id: id,
      type: ancien.type,
      supprimer: supprimer,
      source: ancien.source,
      enLot: ancien.enLot,
    );
  }

  Iterable<Choix> get _spontanes => _choix.values.where((c) => !c.enLot);

  Comptage comptage(TypePhoto type) => type.parComptage
      ? _compter(_spontanes.where((c) => c.type == type))
      : Comptage(
          gardees: gouts.total - gouts.ecartees,
          supprimees: gouts.ecartees,
        );

  /// Avant ce nombre de choix, rien ne peut être suggéré.
  static int choixAvant(TypePhoto type) =>
      type.parComptage ? choixMinimum : Gouts.choixMinimum;

  Reponse reponse(TypePhoto type) => _reponses[type] ?? Reponse.aucune;

  /// Modifiable à tout moment. [Reponse.non] coupe le type.
  void repondre(TypePhoto type, Reponse reponse) => _reponses[type] = reponse;

  EtatType etat(TypePhoto type) {
    final reponse = this.reponse(type);
    if (reponse == Reponse.non) return EtatType.coupe;
    if (!type.parComptage) {
      return switch ((reponse, gouts.seuil)) {
        (Reponse.aucune, null) => EtatType.apprend,
        (Reponse.aucune, _) => EtatType.aDemander,
        (_, null) =>
          gouts.total < Gouts.choixMinimum
              ? EtatType.apprend
              : EtatType.enPause,
        _ => EtatType.actif,
      };
    }
    final choix = _spontanes.where((c) => c.type == type).toList();
    if (choix.length < choixMinimum) return EtatType.apprend;
    final tous = _compter(choix);
    if (reponse == Reponse.aucune) {
      return tous.supprimees * 100 >= tous.total * tendanceNette
          ? EtatType.aDemander
          : EtatType.apprend;
    }
    final derniers = _compter(_derniers(choix, fenetre));
    final enPause = [
      tous,
      derniers,
    ].any((c) => c.gardees * 100 >= c.total * pause);
    return enPause ? EtatType.enPause : EtatType.actif;
  }

  /// Le type sur lequel poser la question, s'il y en a un.
  TypePhoto? get question =>
      TypePhoto.values.where((t) => etat(t) == EtatType.aDemander).firstOrNull;

  /// Suggestions visées dans un paquet, selon les dernières jugées une par une.
  ///
  /// Au moins une tant qu'un type est actif : sans suggestion à juger, la part
  /// ne pourrait plus remonter. C'est la pause qui ramène à zéro.
  int get suggestionsParPaquet {
    var quota = 0;
    for (final type in TypePhoto.values) {
      if (etat(type) != EtatType.actif) continue;
      final jugees = type.parComptage
          ? [
              for (final c in _spontanes)
                if (c.source == Source.suggestion && c.type == type)
                  c.supprimer,
            ]
          : gouts.suggestionsJugees;
      // Le type le mieux suivi décide : un autre, mal suivi, se met en pause.
      quota = max(quota, _quota(jugees));
    }
    return quota;
  }

  static int _quota(List<bool> jugees) {
    if (jugees.length < fenetre) return suggestionsAuDepart;
    final acceptees = jugees
        .skip(jugees.length - fenetre)
        .where((suivie) => suivie)
        .length;
    return max(1, (suggestionsMax * acceptees / fenetre).round());
  }

  /// Les exclusions, quelle que soit la tendance du type.
  static bool suggestionPermise(PhotoATrier photo, DateTime maintenant) =>
      (photo.type.parComptage || photo.ressemblance != null) &&
      !photo.favori &&
      photo.visage != true &&
      photo.code == false &&
      photo.semblable == false &&
      // Une date absente devient souvent 1970 : la photo semblerait ancienne.
      photo.date.year >= 2000 &&
      maintenant.difference(photo.date) >= photo.type.ageMinimal;

  /// Ordonne toutes les [photos] restantes, données de la plus récente à la
  /// plus ancienne, en paquets de [taillePaquet].
  ///
  /// À rappeler à la fin de chaque paquet, avec les sources déjà montrées dans
  /// [precedentes], pour que la part de suggestions suive les derniers choix.
  List<PhotoPlacee> composer(
    Iterable<PhotoATrier> photos, {
    required Random hasard,
    required DateTime maintenant,
    List<Source> precedentes = const [],
  }) {
    final comptages = {
      for (final t in TypePhoto.values)
        if (etat(t) == EtatType.actif) t: comptage(t),
    };
    bool suggerable(PhotoATrier p) =>
        comptages.containsKey(p.type) && suggestionPermise(p, maintenant);

    final uniques = <String, PhotoATrier>{};
    for (final p in photos) {
      uniques.putIfAbsent(p.id, () => p);
    }
    final reserves = [
      for (final passee in [false, true])
        _Reserve(
          uniques.values.where((p) => p.passee == passee).toList(),
          suggerable,
          hasard,
        ),
    ];
    final quota = suggestionsParPaquet;
    var affilee = precedentes.reversed
        .takeWhile((s) => s == Source.suggestion)
        .length;
    final places = <PhotoPlacee>[];
    while (places.length < uniques.length) {
      for (final prevue in _plan(quota, affilee, hasard)) {
        final reserve = reserves.where((r) => !r.vide).firstOrNull;
        if (reserve == null) break;
        final suggestion = prevue == Source.suggestion
            ? reserve.suggestion()
            : null;
        if (suggestion != null) {
          places.add(
            PhotoPlacee(
              suggestion,
              Source.suggestion,
              suggestion.ressemblance ?? comptages[suggestion.type],
            ),
          );
          affilee++;
          continue;
        }
        affilee = 0;
        places.add(
          prevue == Source.hasard
              ? PhotoPlacee(reserve.auHasard(), Source.hasard)
              : PhotoPlacee(reserve.recente(), Source.recente),
        );
      }
    }
    return places;
  }

  /// Les places d'un paquet, en ordre aléatoire, sans dépasser [affileeMax].
  static List<Source> _plan(int suggestions, int affilee, Random hasard) {
    var s = suggestions;
    var h = hasardParPaquet;
    var autres = taillePaquet - s; // hasard compris
    final plan = <Source>[];
    while (s + autres > 0) {
      // Au-delà de affileeMax par autre photo restante, il serait trop tard
      // pour séparer les suggestions qui restent.
      final obligee = s > affileeMax * autres;
      final possible = s > 0 && affilee < affileeMax;
      if (possible && (obligee || hasard.nextInt(s + autres) < s)) {
        plan.add(Source.suggestion);
        s--;
        affilee++;
      } else {
        final tiree = hasard.nextInt(autres) < h;
        plan.add(tiree ? Source.hasard : Source.recente);
        if (tiree) h--;
        autres--;
        affilee = 0;
      }
    }
    return plan;
  }

  static Comptage _compter(Iterable<Choix> choix) {
    var gardees = 0, supprimees = 0;
    for (final c in choix) {
      c.supprimer ? supprimees++ : gardees++;
    }
    return Comptage(gardees: gardees, supprimees: supprimees);
  }

  static Iterable<Choix> _derniers(List<Choix> choix, int nombre) =>
      choix.skip(max(0, choix.length - nombre));

  Map<String, Object> versJson() => {
    'version': 1,
    'reponses': {for (final r in _reponses.entries) r.key.name: r.value.name},
    'choix': [
      for (final c in _choix.values)
        {
          'id': c.id,
          'type': c.type.name,
          'supprimer': c.supprimer,
          'source': c.source.name,
          'enLot': c.enLot,
        },
    ],
  };

  /// Ce qui est illisible est ignoré : au pire l'application repose la question.
  factory Apprentissage.depuisJson(Object? json, [Gouts? gouts]) {
    final lu = Apprentissage(gouts);
    if (json is! Map) return lu;
    if (json['reponses'] case final Map reponses) {
      for (final r in reponses.entries) {
        final type = TypePhoto.values.asNameMap()[r.key];
        final reponse = Reponse.values.asNameMap()[r.value];
        if (type != null && reponse != null) lu.repondre(type, reponse);
      }
    }
    if (json['choix'] case final List choix) {
      for (final c in choix) {
        if (c case {
          'id': final String id,
          'type': final String type,
          'supprimer': final bool supprimer,
          'source': final String source,
          'enLot': final bool enLot,
        }) {
          final typeLu = TypePhoto.values.asNameMap()[type];
          final sourceLue = Source.values.asNameMap()[source];
          if (typeLu == null || sourceLue == null) continue;
          lu.noter(
            Choix(
              id: id,
              type: typeLu,
              supprimer: supprimer,
              source: sourceLue,
              enLot: enLot,
            ),
          );
        }
      }
    }
    return lu;
  }
}

/// Les photos à placer. Chaque liste ignore celles que les autres ont prises,
/// ce qui évite de retirer un élément au milieu d'une longue liste.
class _Reserve {
  _Reserve(this._recentes, bool Function(PhotoATrier) suggerable, this._hasard)
    : _suggestions = _recentes.where(suggerable).toList(),
      _melange = [..._recentes];

  final List<PhotoATrier> _recentes;
  final List<PhotoATrier> _suggestions;
  final List<PhotoATrier> _melange;
  final Random _hasard;
  final _prises = <String>{};
  var _iRecente = 0;
  var _iSuggestion = 0;

  bool get vide => _prises.length == _recentes.length;

  PhotoATrier recente() {
    while (true) {
      final photo = _recentes[_iRecente++];
      if (_prises.add(photo.id)) return photo;
    }
  }

  PhotoATrier? suggestion() {
    while (_iSuggestion < _suggestions.length) {
      final photo = _suggestions[_iSuggestion++];
      if (_prises.add(photo.id)) return photo;
    }
    return null;
  }

  PhotoATrier auHasard() {
    while (true) {
      final i = _hasard.nextInt(_melange.length);
      final photo = _melange[i];
      _melange[i] = _melange.last;
      _melange.removeLast();
      if (_prises.add(photo.id)) return photo;
    }
  }
}
