import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:swipe_photos/essai_ia.dart';
import 'package:swipe_photos/gouts.dart';

import 'gouts_test.dart' show regard;

void main() {
  final vu = regard(0, Random(1));
  String? note;
  EssaiIa ouvrir() =>
      EssaiIa(lire: () async => note, ecrire: (e) async => note = e);

  /// L'application se ferme pendant l'essai : il ne finit jamais.
  Future<void> arret() async {
    unawaited(ouvrir().tenter(() => Completer<Regard>().future));
    await pumpEventQueue();
    expect(note, startsWith('essai'));
  }

  /// Vrai si les modèles ont été appelés.
  Future<bool> essaye(EssaiIa essai) async {
    var appele = false;
    try {
      await essai.tenter(() async {
        appele = true;
        return vu;
      });
    } on StateError {
      // sans les modèles
    }
    return appele;
  }

  setUp(() => note = null);

  test('tout va bien : la note est retirée, rien ne change ensuite', () async {
    expect(await essaye(ouvrir()), isTrue);
    expect(note, 'repos 0');
    expect(await essaye(ouvrir()), isTrue);
  });

  test(
    'après un arrêt, une ouverture sans les modèles, puis un essai',
    () async {
      await arret();
      final essai = ouvrir();
      expect(await essaye(essai), isFalse);
      expect(await essaye(essai), isFalse, reason: 'jusqu’à la fermeture');
      expect(await essaye(ouvrir()), isTrue);
      expect(note, 'repos 0', reason: 'une réussite efface les arrêts');
    },
  );

  test('après deux arrêts de suite, plus jamais', () async {
    await arret();
    expect(await essaye(ouvrir()), isFalse);
    await arret();
    for (var i = 0; i < 4; i++) {
      expect(await essaye(ouvrir()), isFalse);
    }
  });

  test('« Réessayer » redonne sa chance, dans la même ouverture', () async {
    await arret();
    expect(await essaye(ouvrir()), isFalse);
    await arret();
    final essai = ouvrir();
    expect(await essaye(essai), isFalse);
    await essai.reessayer();
    expect(await essaye(essai), isTrue);
    expect(note, 'repos 0');
  });

  test('une photo illisible ne retire pas la protection', () async {
    final essai = ouvrir();
    await expectLater(
      essai.tenter(() async => throw StateError('aperçu')),
      throwsStateError,
    );
    expect(note, 'repos 0');
    unawaited(essai.tenter(() => Completer<Regard>().future));
    await pumpEventQueue();
    expect(note, 'essai 0');
  });

  test('sans pouvoir poser la note, les modèles ne sont pas chargés', () async {
    final essai = EssaiIa(
      lire: () async => null,
      ecrire: (_) async => throw StateError('mémoire pleine'),
    );
    expect(await essaye(essai), isFalse);
  });
}
