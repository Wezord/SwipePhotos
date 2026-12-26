import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:swipe_photos/apprentissage.dart';

final maintenant = DateTime(2026, 6, 1);

PhotoATrier photo(
  int i, {
  TypePhoto type = TypePhoto.autre,
  int age = 100,
  bool favori = false,
  bool? visage,
  bool? code = false,
  bool? semblable = false,
  bool passee = false,
}) => PhotoATrier(
  id: '$i',
  date: maintenant.subtract(Duration(days: age)),
  type: type,
  favori: favori,
  visage: visage,
  code: code,
  semblable: semblable,
  passee: passee,
);

/// « x » supprime une capture, « o » la garde.
void juger(
  Apprentissage a,
  String choix, {
  Source source = Source.recente,
  bool enLot = false,
}) {
  for (final c in choix.split('')) {
    a.noter(
      Choix(
        id: 'c${a.choix.length}',
        type: TypePhoto.capture,
        supprimer: c == 'x',
        source: source,
        enLot: enLot,
      ),
    );
  }
}

Apprentissage actif() {
  final a = Apprentissage();
  juger(a, 'xxxxxxxo');
  a.repondre(TypePhoto.capture, Reponse.oui);
  return a;
}

List<PhotoPlacee> composer(
  Apprentissage a,
  Iterable<PhotoATrier> photos, {
  int graine = 1,
  List<Source> precedentes = const [],
}) => a.composer(
  photos,
  hasard: Random(graine),
  maintenant: maintenant,
  precedentes: precedentes,
);

int nombre(Iterable<PhotoPlacee> places, Source source) =>
    places.where((p) => p.source == source).length;

void main() {
  const capture = TypePhoto.capture;

  group('dossier', () {
    test('reconnaît les captures', () {
      for (final d in [
        'Pictures/Screenshots/',
        'DCIM/Screenshots',
        'dcim/SCREENSHOTS/',
        'Pictures/Screen_Shots/',
        'Pictures/ScreenCapture/',
        'Pictures/Captures d’écran/',
        "Pictures/Capture d'e\u0301cran/",
        'Pictures/Capturas de pantalla/',
        'Pictures/Capturas de ecrã/',
        'DCIM/截屏/',
      ]) {
        expect(typeDepuisDossier(d), capture, reason: d);
      }
    });

    test('laisse les autres albums tranquilles', () {
      for (final d in [
        null,
        '',
        '/',
        'DCIM/Camera/',
        'Pictures/Captures/',
        'Pictures/Screenshots de jeux/',
        'Pictures/Mes screenshots/',
        'Pictures/Screenshots/Recettes/',
        'Pictures/Écran/',
      ]) {
        expect(typeDepuisDossier(d), TypePhoto.autre, reason: '$d');
      }
    });
  });

  group('comptages', () {
    test('les choix en lot ne comptent pas', () {
      final a = Apprentissage();
      juger(a, 'xxo');
      juger(a, 'xxxxxxxxxx', enLot: true);
      expect(a.comptage(capture).supprimees, 2);
      expect(a.comptage(capture).gardees, 1);
      expect(a.comptage(TypePhoto.autre).total, 0);
      a.changer('c3', supprimer: false);
      expect(a.comptage(capture).total, 3);
    });

    test('annuler ou changer corrige le comptage', () {
      final a = Apprentissage();
      juger(a, 'xxx');
      a.changer('c0', supprimer: false);
      a.annuler('c1');
      a.annuler('inconnu');
      a.changer('inconnu', supprimer: true);
      expect(a.comptage(capture).supprimees, 1);
      expect(a.comptage(capture).gardees, 1);
    });
  });

  group('question', () {
    test('posée au 8e choix si la tendance est nette', () {
      final a = Apprentissage();
      juger(a, 'xxxxxxx');
      expect(a.question, isNull);
      juger(a, 'o');
      expect(a.question, capture);
      expect(a.suggestionsParPaquet, 0);
      a.annuler('c0');
      expect(a.question, isNull);
    });

    test('pas de question à 6 sur 8, ni si tout est gardé', () {
      for (final choix in ['xxxxxxoo', 'oooooooooo']) {
        final a = Apprentissage();
        juger(a, choix);
        expect(a.etat(capture), EtatType.apprend);
      }
    });

    test('« autre » ne se compte pas : sans preuve par l’image, rien', () {
      final a = Apprentissage();
      for (var i = 0; i < 20; i++) {
        a.noter(Choix(id: '$i', type: TypePhoto.autre, supprimer: true));
      }
      a.repondre(TypePhoto.autre, Reponse.oui);
      expect(a.question, isNull);
      expect(a.etat(TypePhoto.autre), EtatType.apprend);
      final places = composer(a, [for (var i = 0; i < 40; i++) photo(i)]);
      expect(nombre(places, Source.suggestion), 0);
    });

    test('un non coupe le type, et reste modifiable', () {
      final a = actif();
      a.repondre(capture, Reponse.non);
      expect(a.etat(capture), EtatType.coupe);
      expect(a.question, isNull);
      expect(a.suggestionsParPaquet, 0);
      a.repondre(capture, Reponse.oui);
      expect(a.etat(capture), EtatType.actif);
    });

    test('un oui donné trop tôt attend les 8 choix', () {
      final a = Apprentissage()..repondre(capture, Reponse.oui);
      juger(a, 'xxxxxxx');
      expect(a.suggestionsParPaquet, 0);
      juger(a, 'x');
      expect(a.suggestionsParPaquet, greaterThan(0));
    });
  });

  test('pause à 4 gardées sur les 8 dernières, puis reprise', () {
    final a = actif();
    juger(a, 'x' * 100);
    juger(a, 'ooo');
    expect(a.etat(capture), EtatType.actif);
    juger(a, 'o');
    expect(a.etat(capture), EtatType.enPause);
    expect(a.suggestionsParPaquet, 0);
    juger(a, 'xxxxx');
    expect(a.etat(capture), EtatType.actif);
  });

  test('la part de suggestions suit leur acceptation', () {
    final a = actif();
    expect(a.suggestionsParPaquet, Apprentissage.suggestionsAuDepart);
    juger(a, 'xxxxxxxx', source: Source.suggestion);
    expect(a.suggestionsParPaquet, 5);
    juger(a, 'ooo', source: Source.suggestion);
    expect(a.suggestionsParPaquet, 3);
    juger(a, 'x' * 8, source: Source.suggestion);
    expect(a.suggestionsParPaquet, 5);
    // Des suggestions refusées, mais l'habitude générale tient : jamais zéro.
    juger(a, 'ooo', source: Source.suggestion);
    juger(a, 'xxxxxxxx');
    juger(a, 'ooo', source: Source.suggestion);
    juger(a, 'xxxxxxxx');
    juger(a, 'oo', source: Source.suggestion);
    expect(a.etat(capture), EtatType.actif);
    expect(a.suggestionsParPaquet, 1);
  });

  test('exclusions', () {
    bool permise(PhotoATrier p) =>
        Apprentissage.suggestionPermise(p, maintenant);
    expect(permise(photo(0, type: capture, age: 30)), isTrue);
    expect(permise(photo(0, type: capture, visage: false)), isTrue);
    expect(permise(photo(0, type: capture, age: 29)), isFalse);
    expect(permise(photo(0, type: capture, age: -5)), isFalse);
    expect(permise(photo(0, type: capture, favori: true)), isFalse);
    expect(permise(photo(0, type: capture, visage: true)), isFalse);
    expect(permise(photo(0, type: capture, code: true)), isFalse);
    expect(permise(photo(0, type: capture, code: null)), isFalse);
    expect(permise(photo(0, type: capture, semblable: true)), isFalse);
    expect(permise(photo(0, type: capture, semblable: null)), isFalse);
    expect(permise(photo(0)), isFalse);
    expect(
      permise(
        PhotoATrier(
          id: '0',
          date: DateTime(1970),
          type: capture,
          code: false,
          semblable: false,
        ),
      ),
      isFalse,
    );
  });

  group('paquet', () {
    test('sans suggestion : récentes dans l’ordre et 2 au hasard sur 8', () {
      final places = composer(Apprentissage(), [
        for (var i = 0; i < 80; i++) photo(i, type: capture),
      ]);
      for (var i = 0; i < 80; i += 8) {
        expect(nombre(places.skip(i).take(8), Source.hasard), 2);
      }
      expect(nombre(places, Source.suggestion), 0);
      final recentes = [
        for (final p in places)
          if (p.source == Source.recente) int.parse(p.photo.id),
      ];
      expect(recentes, [...recentes]..sort());
    });

    test('la raison accompagne les suggestions seulement', () {
      final places = composer(actif(), [
        for (var i = 0; i < 40; i++) photo(i, type: capture),
      ]);
      expect(nombre(places, Source.suggestion), greaterThan(0));
      for (final p in places) {
        expect(p.raison != null, p.source == Source.suggestion);
      }
      final raison =
          places.firstWhere((p) => p.raison != null).raison! as Comptage;
      expect((raison.supprimees, raison.total), (7, 8));
    });

    test('une photo passée revient après toutes les autres', () {
      final places = composer(actif(), [
        for (var i = 0; i < 40; i++) photo(i, type: capture, passee: i < 5),
      ]);
      expect(places.take(35).any((p) => p.photo.passee), isFalse);
      expect(places.skip(35).every((p) => p.photo.passee), isTrue);
    });

    test('un identifiant en double n’apparaît qu’une fois', () {
      expect(composer(actif(), [photo(1), photo(1), photo(2)]), hasLength(2));
    });

    test('même graine, même paquet', () {
      final photos = [for (var i = 0; i < 50; i++) photo(i, type: capture)];
      List<String> ids() => [
        for (final p in composer(actif(), photos, graine: 7)) p.photo.id,
      ];
      expect(ids(), ids());
    });
  });

  test('invariants sur 500 galeries tirées au hasard', () {
    var maximumVu = 0;
    for (var graine = 0; graine < 500; graine++) {
      final r = Random(graine);
      final taille = r.nextInt(120);
      final photos = [
        for (var i = 0; i < taille; i++)
          photo(
            i,
            type: r.nextInt(4) > 0 ? capture : TypePhoto.autre,
            age: r.nextInt(200),
            favori: r.nextInt(10) == 0,
            visage: [null, true, false][r.nextInt(3)],
            passee: r.nextInt(10) == 0,
          ),
      ];
      final a = actif();
      final refus = r.nextInt(4);
      juger(a, 'o' * refus + 'x' * (8 - refus), source: Source.suggestion);
      final quota = a.suggestionsParPaquet;
      final precedentes = List.filled(r.nextInt(4), Source.suggestion);
      final places = composer(
        a,
        photos,
        graine: graine,
        precedentes: precedentes,
      );

      expect(places, hasLength(photos.length));
      expect(
        {for (final p in places) p.photo.id},
        {for (final p in photos) p.id},
      );
      for (var i = 0; i < places.length; i += 8) {
        final paquet = places.skip(i).take(8).toList();
        final suggestions = nombre(paquet, Source.suggestion);
        maximumVu = max(maximumVu, suggestions);
        expect(suggestions, lessThanOrEqualTo(quota));
        expect(
          nombre(paquet, Source.hasard),
          paquet.length == 8 ? 2 : lessThanOrEqualTo(2),
        );
      }
      var affilee = 0;
      for (final s in [...precedentes, for (final p in places) p.source]) {
        affilee = s == Source.suggestion ? affilee + 1 : 0;
        expect(affilee, lessThanOrEqualTo(3), reason: 'graine $graine');
      }
      for (final p in places.where((p) => p.source == Source.suggestion)) {
        expect(Apprentissage.suggestionPermise(p.photo, maintenant), isTrue);
      }
    }
    expect(maximumVu, 5);
  });

  test('recomposer à chaque paquet ne perd ni ne répète aucune photo', () {
    final a = actif();
    final r = Random(3);
    var restantes = [for (var i = 0; i < 300; i++) photo(i, type: capture)];
    final vues = <String>[];
    final sources = <Source>[];
    while (restantes.isNotEmpty) {
      final paquet = a
          .composer(
            restantes,
            hasard: r,
            maintenant: maintenant,
            precedentes: sources,
          )
          .take(8)
          .toList();
      for (final p in paquet) {
        vues.add(p.photo.id);
        sources.add(p.source);
        a.noter(
          Choix(
            id: p.photo.id,
            type: p.photo.type,
            supprimer: r.nextInt(10) < 8,
            source: p.source,
          ),
        );
      }
      final faites = {for (final p in paquet) p.photo.id};
      restantes = [
        for (final p in restantes)
          if (!faites.contains(p.id)) p,
      ];
    }
    expect(vues, hasLength(300));
    expect(vues.toSet(), hasLength(300));
    var affilee = 0;
    for (final s in sources) {
      affilee = s == Source.suggestion ? affilee + 1 : 0;
      expect(affilee, lessThanOrEqualTo(3));
    }
  });

  test('10 000 photos restent rapides', () {
    final photos = [
      for (var i = 0; i < 10000; i++)
        photo(i, type: i.isEven ? capture : TypePhoto.autre),
    ];
    final chrono = Stopwatch()..start();
    expect(composer(actif(), photos), hasLength(10000));
    // Large, pour ne pas échouer sur une machine chargée : un algorithme
    // quadratique prendrait bien plus.
    expect(chrono.elapsedMilliseconds, lessThan(1000));
  });

  group('JSON', () {
    test('aller-retour complet', () {
      final a = actif();
      juger(a, 'xo', source: Source.suggestion, enLot: true);
      final texte = jsonEncode(a.versJson());
      final b = Apprentissage.depuisJson(jsonDecode(texte));
      expect(jsonEncode(b.versJson()), texte);
      expect(b.etat(capture), EtatType.actif);
      expect(b.comptage(capture).total, 8);
    });

    test('des données abîmées ne valent jamais un oui', () {
      for (final json in [
        null,
        'texte',
        {'reponses': 3, 'choix': {}},
        {
          'reponses': {'capture': 'peut-être', 'inconnu': 'oui'},
          'choix': [
            1,
            {'id': 'a'},
            {
              'id': 'a',
              'type': 'inconnu',
              'supprimer': true,
              'source': 'recente',
              'enLot': false,
            },
          ],
        },
      ]) {
        final a = Apprentissage.depuisJson(json);
        expect(a.reponse(capture), Reponse.aucune);
        expect(a.choix, isEmpty);
      }
    });
  });
}
