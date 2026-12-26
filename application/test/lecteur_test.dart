import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:swipe_photos/galerie.dart';
import 'package:swipe_photos/langues/textes.dart';
import 'package:swipe_photos/lecteur.dart';
import 'package:swipe_photos/tri.dart';
// Fournie avec video_player, pour simuler le lecteur du téléphone.
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'tri_test.dart' show FausseGalerie, FausseMemoire, telephone;

/// Le lecteur du téléphone. Ne répond que quand le test le demande.
class FauxLecteur extends VideoPlayerPlatform {
  /// play, pause, volume et dispose, dans l'ordre.
  final appels = <String>[];
  // `onCancel` : sans lui, la fermeture sort de l'horloge simulée des tests.
  final evenements = StreamController<VideoEvent>(onCancel: () async {});

  /// Ce qui se passe à la création : nul pour réussir.
  Future<int?> Function()? creation;

  void prete() => evenements.add(
    VideoEvent(
      eventType: VideoEventType.initialized,
      duration: const Duration(seconds: 65),
      size: const Size(400, 300),
    ),
  );

  void enErreur() => evenements.addError(
    PlatformException(code: 'VideoError', message: 'fichier abîmé'),
  );

  @override
  Future<void> init() async {}
  @override
  Future<int?> createWithOptions(VideoCreationOptions options) =>
      creation?.call() ?? Future.value(1);
  @override
  Future<void> dispose(int playerId) async => appels.add('dispose');
  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => evenements.stream;
  @override
  Future<void> play(int playerId) async => appels.add('play');
  @override
  Future<void> pause(int playerId) async => appels.add('pause');
  @override
  Future<void> setVolume(int playerId, double volume) async =>
      appels.add('volume $volume');
  @override
  Future<void> setLooping(int playerId, bool looping) async {}
  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}
  @override
  Future<void> setPreventsDisplaySleepDuringVideoPlayback(
    int playerId,
    bool preventsDisplaySleepDuringVideoPlayback,
  ) async {}
  @override
  Future<void> seekTo(int playerId, Duration position) async {}
  @override
  Future<Duration> getPosition(int playerId) async => Duration.zero;
  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const SizedBox.expand();
}

class GalerieLisible extends FausseGalerie {
  GalerieLisible(List<Photo> contenu) : super(contenu, Media.video);

  @override
  Future<Uri?> adresse(Photo video) async =>
      Uri.parse('content://media/${video.id}');
}

void main() {
  late FauxLecteur lecteur;
  late Tri tri;
  late List<bool> choix;
  late List<bool> lectures;

  final video = Photo(
    id: 'v1',
    date: DateTime(2026, 1, 28),
    largeur: 400,
    hauteur: 300,
    duree: const Duration(seconds: 65),
  );
  final echec = find.textContaining('Lecture impossible');

  /// Avance sans attendre la fin des animations : la lecture n'en a pas.
  Future<void> avancer(WidgetTester t, [Duration? duree]) async {
    await t.pump(duree);
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  /// Ouvre la vidéo depuis une page, comme le tri ou la relecture.
  Future<void> ouvrir(WidgetTester t) async {
    telephone(t);
    lecteur = FauxLecteur();
    VideoPlayerPlatform.instance = lecteur;
    // Sans attendre : la fermeture ne finit jamais si personne n'a écouté.
    addTearDown(() => unawaited(lecteur.evenements.close()));
    tri = Tri(GalerieLisible([video]), FausseMemoire());
    choix = [];
    lectures = [];
    tri.addListener(() => lectures.add(!tri.illisible(video)));
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr')],
        localizationsDelegates: const [
          ChargeurTextes(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                lireVideo(context, tri, video, choisir: (s) => choix.add(s)),
            child: const Text('Ouvrir'),
          ),
        ),
      ),
    );
  }

  Future<void> toucher(WidgetTester t) async {
    await t.tap(find.text('Ouvrir'));
    await avancer(t);
  }

  testWidgets('la lecture commence seule, sans le son', (t) async {
    await ouvrir(t);
    tri.noterLecture(video, reussie: false);
    await toucher(t);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(lecteur.appels, isNot(contains('play')));
    lecteur.prete();
    await avancer(t);
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(find.text('0:00 / 1:05'), findsOneWidget);
    expect(
      lecteur.appels.indexOf('volume 0.0'),
      lessThan(lecteur.appels.indexOf('play')),
    );
    expect(lecteur.appels, contains('volume 0.0'));
    expect(tri.illisible(video), isFalse);

    await t.tap(find.byTooltip('Activer le son'));
    await avancer(t);
    expect(lecteur.appels.last, 'volume 1.0');
    await t.tap(find.byTooltip('Pause'));
    await avancer(t);
    expect(lecteur.appels.last, 'pause');
    expect(find.byTooltip('Lire'), findsOneWidget);
  });

  testWidgets('une vidéo abîmée le dit, et on peut quand même choisir', (
    t,
  ) async {
    await ouvrir(t);
    await toucher(t);
    lecteur.enErreur();
    await avancer(t);
    expect(echec, findsOneWidget);
    expect(tri.illisible(video), isTrue);
    expect(lecteur.appels, contains('dispose'));
    expect(lecteur.appels, isNot(contains('play')));
    await t.tap(find.text('Garder'));
    await avancer(t);
    expect(choix, [false]);
  });

  testWidgets('une erreur pendant la lecture est signalée une fois', (t) async {
    await ouvrir(t);
    await toucher(t);
    lecteur.prete();
    await avancer(t);
    expect(tri.illisible(video), isFalse);
    lecteur.enErreur();
    await avancer(t);
    expect(echec, findsOneWidget);
    expect(lectures, [false]);
  });

  testWidgets('sans réponse, l’attente s’arrête à 20 secondes', (t) async {
    await ouvrir(t);
    await toucher(t);
    await avancer(t, const Duration(seconds: 18));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tri.illisible(video), isFalse);
    await avancer(t, const Duration(seconds: 2));
    expect(echec, findsOneWidget);
    expect(tri.illisible(video), isTrue);
    expect(lecteur.appels, ['dispose']);
  });

  testWidgets('un lecteur impossible à créer n’attend pas sans fin', (t) async {
    await ouvrir(t);
    lecteur.creation = () async => throw PlatformException(code: 'panne');
    await toucher(t);
    expect(echec, findsOneWidget);
    expect(tri.illisible(video), isTrue);
  });

  testWidgets('une création sans réponse s’arrête aussi à 20 secondes', (
    t,
  ) async {
    await ouvrir(t);
    lecteur.creation = () => Completer<int?>().future;
    await toucher(t);
    await avancer(t, const Duration(seconds: 20));
    expect(echec, findsOneWidget);
    expect(tri.illisible(video), isTrue);
  });

  testWidgets('choisir ferme le lecteur et arrête la lecture', (t) async {
    await ouvrir(t);
    await toucher(t);
    lecteur.prete();
    await avancer(t);
    expect(choix, isEmpty);
    await t.tap(find.text('Supprimer'));
    await avancer(t);
    expect(choix, [true]);
    expect(find.byType(EcranLecteur), findsNothing);
    expect(lecteur.appels.last, 'dispose');
    await avancer(t, const Duration(seconds: 2));
    expect(lecteur.appels.last, 'dispose');
  });

  testWidgets('fermer sans choisir ne décide rien', (t) async {
    await ouvrir(t);
    await toucher(t);
    lecteur.prete();
    await avancer(t);
    Navigator.of(t.element(find.byType(EcranLecteur))).pop();
    await avancer(t);
    expect(choix, isEmpty);
    expect(lecteur.appels.last, 'dispose');
  });

  testWidgets('choisir pendant l’ouverture : la vidéo ne démarre jamais', (
    t,
  ) async {
    await ouvrir(t);
    await toucher(t);
    await t.tap(find.text('Supprimer'));
    await avancer(t);
    expect(choix, [true]);
    lecteur.prete();
    await avancer(t);
    expect(lecteur.appels, isNot(contains('play')));
    expect(lecteur.appels, contains('dispose'));
    expect(tri.illisible(video), isFalse);
  });

  testWidgets('quitter l’application met en pause', (t) async {
    addTearDown(
      () => t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
    );
    await ouvrir(t);
    await toucher(t);
    lecteur.prete();
    await avancer(t);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await avancer(t);
    expect(lecteur.appels.last, 'pause');
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await avancer(t);
    expect(lecteur.appels.last, 'pause');
  });

  testWidgets('prête pendant que l’application est quittée : pas de lecture', (
    t,
  ) async {
    addTearDown(
      () => t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
    );
    await ouvrir(t);
    tri.noterLecture(video, reussie: false); // un essai précédent, raté
    await toucher(t);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    lecteur.prete();
    await avancer(t);
    expect(lecteur.appels, isNot(contains('play')));
    expect(tri.illisible(video), isTrue); // pas encore vue
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await avancer(t);
    await t.tap(find.byTooltip('Lire'));
    await avancer(t);
    expect(lecteur.appels, contains('play'));
    expect(tri.illisible(video), isFalse);
  });
}
