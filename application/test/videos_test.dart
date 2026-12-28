import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show BackButton, CustomScrollView, Scrollable;
import 'package:swipe_photos/apparence.dart';
import 'package:swipe_photos/apprentissage.dart';
import 'package:swipe_photos/carte.dart';
import 'package:swipe_photos/galerie.dart';
import 'package:swipe_photos/image_photo.dart';
import 'package:swipe_photos/lecteur.dart';
import 'package:swipe_photos/tri.dart';
import 'package:swipe_photos/videos.dart';

import 'tri_test.dart'
    show FausseGalerie, FausseMemoire, application, ids, images, telephone;

Photo video(int i, {TypePhoto type = TypePhoto.autre, int modifiee = 0}) =>
    Photo(
      id: 'v$i',
      // Toutes au même moment : elles ne doivent pas être groupées pour autant.
      date: DateTime(2026, 1, 28, 12).add(Duration(seconds: i)),
      largeur: 400,
      hauteur: 300,
      type: type,
      modifiee: modifiee,
      duree: Duration(seconds: 65 + i),
    );

void main() {
  late FausseGalerie galeriePhotos, galerieVideos;
  late FausseMemoire memoirePhotos, memoireVideos;
  late Tri photos, tri;
  late Videos videos;

  void ouvrir() {
    photos = Tri(galeriePhotos, memoirePhotos);
    tri = Tri(galerieVideos, memoireVideos);
    videos = Videos(photos, tri);
  }

  setUp(() {
    galeriePhotos = FausseGalerie([
      for (var i = 0; i < 3; i++)
        Photo(
          id: '$i',
          date: DateTime(2026, 1, 1 + i),
          largeur: 400,
          hauteur: 300,
        ),
    ]);
    galerieVideos = FausseGalerie([
      for (var i = 0; i < 5; i++) video(i),
    ], Media.video);
    galerieVideos.lourdes.addAll({
      'v0': 5000000,
      'v1': 90000000,
      'v2': 1000,
      'v3': 700000000,
      'v4': 40000000,
    });
    memoirePhotos = FausseMemoire();
    memoireVideos = FausseMemoire();
    ouvrir();
  });

  Future<void> premiereSession() async {
    await photos.demarrer();
    photos.choisir(photos.courante!, supprimer: true);
    await photos.supprimer(photos.liste);
  }

  test('les plus lourdes d’abord, les passées à la fin', () async {
    await tri.demarrer();
    final vues = <String>[];
    while (tri.courante != null) {
      if (tri.courante!.id == 'v1' && !vues.contains('v1*')) {
        vues.add('v1*');
        tri.passer();
        continue;
      }
      vues.add(tri.courante!.id);
      expect(tri.groupe, isNull);
      expect(tri.suggestion, isNull);
      tri.choisir(tri.courante!, supprimer: false);
    }
    expect(vues, ['v3', 'v1*', 'v4', 'v0', 'v2', 'v1']);
  });

  test('une vidéo raccourcie ailleurs change de place', () async {
    await tri.demarrer();
    expect(tri.courante!.id, 'v3');
    galerieVideos.lourdes['v3'] = 10;
    tri.etat = Etat.refus; // comme au retour des réglages
    await tri.verifierAcces();
    expect(tri.courante!.id, 'v1');
  });

  test('un poids illisible passe en dernier, sans bloquer', () async {
    galerieVideos.lourdes['v3'] = 0;
    await tri.demarrer();
    expect(tri.courante!.id, 'v1');
    expect(tri.restantes, 5);
  });

  test('une galerie lente ne retient pas la première vidéo', () {
    fakeAsync((temps) {
      ouvrir(); // avec cette horloge
      // Le système ne donne aucun poids, et v2 et v3 ne répondent pas.
      galerieVideos.poidsRapides = false;
      final lente = Completer<void>();
      galerieVideos.peseeLente.addAll({'v2': lente, 'v3': lente});
      tri.demarrer();
      temps.elapse(const Duration(milliseconds: 1900));
      expect(tri.etat, Etat.demarrage);
      temps.elapse(const Duration(milliseconds: 200));
      expect(tri.etat, Etat.pret);
      // La plus lourde connue s'affiche, avec la suivante dessous.
      expect(ids(tri.prochaines(3).take(2)), ['v1', 'v4']);
      expect(tri.poidsConnu(tri.courante!), 90000000);
      // Une fois tout pesé, seules les vidéos pas encore à l'écran bougent.
      lente.complete();
      temps.flushMicrotasks();
      expect(ids(tri.prochaines(5)), ['v1', 'v4', 'v3', 'v0', 'v2']);
    });
  });

  test('une vidéo qui ne se laisse jamais peser ne bloque pas la suite', () {
    fakeAsync((temps) {
      ouvrir(); // avec cette horloge
      galerieVideos.poidsRapides = false;
      // Pesées par groupes de 16 : v19 attend le premier groupe.
      galerieVideos.contenu = [for (var i = 0; i < 20; i++) video(i)];
      galerieVideos.lourdes['v19'] = 800000000;
      galerieVideos.peseeLente['v0'] = Completer<void>();
      tri.demarrer();
      temps.elapse(const Duration(seconds: 20));
      expect(ids(tri.prochaines(4)), ['v3', 'v1', 'v19', 'v4']);
      expect(tri.prochaines(20).last.id, 'v0');
    });
  });

  test('des poids qui ne viennent pas ne retiennent pas une suppression', () {
    fakeAsync((temps) {
      ouvrir();
      galerieVideos.poidsRapides = false;
      for (final p in galerieVideos.contenu) {
        galerieVideos.peseeLente[p.id] = Completer<void>();
      }
      tri.demarrer();
      temps.elapse(const Duration(seconds: 20));
      tri.choisir(tri.courante!, supprimer: true);
      Bilan? bilan;
      tri.supprimer(tri.liste).then((b) => bilan = b);
      temps.elapse(const Duration(milliseconds: 2100));
      expect((bilan?.nombre, bilan?.octets), (1, 0));
      expect(tri.corbeille, hasLength(1));
      temps.elapse(const Duration(seconds: 20));
    });
  });

  test('les poids donnés par le système évitent de tout peser', () async {
    for (final p in galerieVideos.contenu) {
      galerieVideos.peseeLente[p.id] = Completer<void>();
    }
    await tri.demarrer();
    expect(ids(tri.prochaines(5)), ['v3', 'v1', 'v4', 'v0', 'v2']);
  });

  test('le total libéré survit à un accès retiré', () async {
    await tri.demarrer();
    tri.choisir(tri.courante!, supprimer: true);
    await tri.supprimer(tri.liste);
    await tri.effacer(tri.corbeille);
    await pumpEventQueue();
    galerieVideos.droit = Acces.refuse;
    ouvrir();
    await tri.demarrer();
    expect(tri.octetsLiberes, 700000000);
  });

  testWidgets('place libérée : cette fois, puis un seul total', (t) async {
    telephone(t);
    memoireVideos.reponse = true;
    ouvrir();
    await premiereSession();
    await tri.demarrer();
    tri.choisir(tri.courante!, supprimer: true);
    await tri.supprimer(tri.liste);
    await t.pumpWidget(application(photos, tri));
    await images(t);
    await t.tap(find.byTooltip('Vos photos'));
    await images(t);
    expect(find.textContaining('ibéré'), findsNothing); // rien à zéro

    Future<void> effacer() async {
      await t.tap(find.text('Dans la corbeille'));
      await images(t);
      await t.ensureVisible(find.textContaining('Supprimer définitivement'));
      await images(t);
      await t.tap(find.textContaining('Supprimer définitivement'));
      await images(t);
    }

    await effacer();
    // La première fois, le total répéterait le même nombre.
    expect(
      find.text('Environ 2,0\u00a0Mo libérés cette fois.'),
      findsOneWidget,
    );
    await t.tap(find.byType(BackButton));
    await images(t);
    expect(find.text('Environ 2,0\u00a0Mo libérés en tout'), findsOneWidget);
    // Laisse partir le premier message.
    await t.pump(const Duration(seconds: 9));
    await images(t);
    await t.tap(find.text('Vos vidéos'));
    await images(t);
    expect(find.text('Environ 2,0\u00a0Mo libérés en tout'), findsOneWidget);
    await effacer();
    const total =
        'Environ 702,0\u00a0Mo libérés en tout, photos et vidéos ensemble';
    expect(
      find.text('Environ 700,0\u00a0Mo libérés cette fois.\n$total.'),
      findsOneWidget,
    );
    await t.tap(find.byType(BackButton));
    await images(t);
    expect(find.text(total), findsOneWidget);
  });

  testWidgets('la corbeille dit quand tout s’efface, et on peut la laisser', (
    t,
  ) async {
    telephone(t);
    memoireVideos.reponse = true;
    ouvrir();
    await photos.demarrer();
    await tri.demarrer();
    tri.choisir(tri.courante!, supprimer: true);
    tri.choisir(tri.courante!, supprimer: true);
    await tri.supprimer(tri.liste);
    await t.pumpWidget(application(photos, tri));
    await images(t);
    await t.tap(find.byTooltip('Vos photos'));
    await images(t);
    await t.tap(find.text('Vos vidéos'));
    await images(t);

    Future<void> attendre(Map<String, DateTime> fins, String texte) async {
      galerieVideos.fins = fins;
      await t.tap(find.text('Dans la corbeille'));
      await images(t);
      expect(find.textContaining(texte), findsOneWidget);
      expect(find.text('Reprendre'), findsNWidgets(2));
      await t.scrollUntilVisible(
        find.text('Laisser dans la corbeille'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await images(t);
      await t.tap(find.text('Laisser dans la corbeille'));
      await images(t);
      expect(find.text('Dans la corbeille'), findsOneWidget);
    }

    final debut = DateTime(2100, 1, 23, 8), fin = DateTime(2100, 1, 25);
    const environ = 'en général au bout de 30 jours';
    await attendre({}, environ);
    await attendre({'v3': debut}, environ); // une date manque
    await attendre({'v3': debut, 'v1': DateTime(2020)}, environ); // dépassée
    await attendre({
      'v3': debut,
      'v1': debut,
    }, 'vers le 23 janvier 2100. Pour en sauver une, touchez « Reprendre »');
    await attendre({
      'v3': fin,
      'v1': debut,
    }, 'entre le 23 janvier 2100 et le 25 janvier 2100 environ');
    expect(galerieVideos.effacees, isEmpty);
    expect(tri.corbeille, hasLength(2));
  });

  test('jamais de suggestion ni de question sur les vidéos', () async {
    galerieVideos.contenu = [for (var i = 0; i < 40; i++) video(i)];
    await tri.demarrer();
    while (tri.courante != null) {
      expect(tri.question, isNull);
      expect(tri.suggestion, isNull);
      tri.choisir(tri.courante!, supprimer: true);
    }
    expect(galerieVideos.analysees, isEmpty);
    expect(galerieVideos.signees, isEmpty);
  });

  test('mêmes protections : liste, confirmation, corbeille, reprise', () async {
    await tri.demarrer();
    tri.choisir(tri.courante!, supprimer: true);
    tri.choisir(tri.courante!, supprimer: true);
    expect(galerieVideos.demandes, isEmpty);
    galerieVideos.accepte = false;
    expect((await tri.supprimer(tri.liste)).nombre, 0);
    expect(ids(tri.liste), ['v3', 'v1']);
    galerieVideos.accepte = true;
    // Modifiée pendant ce temps : elle ne part pas.
    galerieVideos.contenu = [
      for (final p in galerieVideos.contenu)
        p.id == 'v1' ? video(1, modifiee: 9) : p,
    ];
    final bilan = await tri.supprimer(tri.liste);
    expect((bilan.nombre, bilan.introuvables), (1, 1));
    expect(bilan.octets, 700000000);

    // Tout est retrouvé à l'ouverture suivante, durée comprise.
    ouvrir();
    await tri.demarrer();
    expect(ids(tri.corbeille), ['v3']);
    expect(tri.corbeille.single.duree, const Duration(seconds: 68));
    expect(tri.poidsDe(tri.corbeille), 700000000);
    expect(await tri.restaurer(tri.corbeille), 1);
    expect(tri.corbeille, isEmpty);
  });

  test('suppression définitive : la place compte, à part des photos', () async {
    await tri.demarrer();
    tri.choisir(tri.courante!, supprimer: true);
    await tri.supprimer(tri.liste);
    expect(tri.octetsLiberes, 0);
    await tri.effacer(tri.corbeille);
    expect(tri.octetsLiberes, 700000000);
    expect(photos.octetsLiberes, 0);
  });

  test('proposées seulement après une première session réussie', () async {
    await photos.demarrer();
    await videos.demarrer();
    expect(videos.aProposer, isFalse);
    photos.choisir(photos.courante!, supprimer: true);
    expect(videos.aProposer, isFalse);
    galeriePhotos.accepte = false;
    await photos.supprimer(photos.liste);
    expect(videos.aProposer, isFalse);
    galeriePhotos.accepte = true;
    await photos.supprimer(photos.liste);
    expect(videos.aProposer, isTrue);
    // Rien n'a été lu avant l'accord.
    expect(tri.etat, Etat.demarrage);
  });

  test('« Pas maintenant » n’est pas redemandé, « oui » est retenu', () async {
    await premiereSession();
    await videos.demarrer();
    await videos.pasMaintenant();
    expect(videos.aProposer, isFalse);
    ouvrir();
    await photos.demarrer();
    await videos.demarrer();
    expect((videos.aProposer, videos.ajoutees), (false, false));
    expect(tri.etat, Etat.demarrage);
    await videos.ajouter();
    expect(tri.etat, Etat.pret);
    ouvrir();
    await photos.demarrer();
    await videos.demarrer();
    expect(tri.courante!.id, 'v3');
  });

  test('un accès refusé laisse les photos intactes', () async {
    galerieVideos.droit = Acces.refuse;
    await premiereSession();
    await videos.demarrer();
    await videos.ajouter();
    expect(tri.etat, Etat.refus);
    expect(photos.etat, Etat.pret);
    expect(photos.choisir(photos.courante!, supprimer: false), isTrue);
  });

  testWidgets('du bilan des photos au tri des vidéos', (t) async {
    telephone(t);
    ouvrir(); // dans la zone du test, dont l'horloge est simulée
    await photos.demarrer();
    await t.pumpWidget(application(photos, tri));
    await images(t);
    await t.tap(find.text('Supprimer'));
    await images(t);
    await t.tap(find.text('Vérifier'));
    await images(t);
    await t.tap(find.textContaining('Supprimer 1 photo'));
    await images(t);
    expect(find.textContaining('Google Photos'), findsOneWidget);
    expect(galeriePhotos.demandes, isEmpty);
    await t.tap(find.text('Annuler'));
    await images(t);
    expect(galeriePhotos.demandes, isEmpty);
    await t.tap(find.textContaining('Supprimer 1 photo'));
    await images(t);
    await t.tap(find.textContaining('continuer'));
    await images(t);
    expect(find.textContaining('Et vos vidéos ?'), findsOneWidget);
    await t.ensureVisible(find.text('Ajouter mes vidéos'));
    await t.pumpAndSettle();
    await t.tap(find.text('Ajouter mes vidéos'));
    await images(t);
    expect(find.text('Trier aussi vos vidéos ?'), findsOneWidget);
    await t.tap(find.text('Ajouter mes vidéos'));
    await images(t);
    expect(find.textContaining('700,0\u00a0Mo'), findsOneWidget);
    expect(find.textContaining('1:08'), findsWidgets);
    expect(find.byType(SignesVideo), findsWidgets);

    // Une vidéo illisible le dit, et on peut quand même choisir.
    await t.tap(find.byType(Carte));
    await images(t);
    expect(find.byType(EcranLecteur), findsOneWidget);
    expect(find.textContaining('Lecture impossible'), findsOneWidget);
    await t.tap(find.text('Supprimer'));
    await images(t);
    expect(find.byType(EcranLecteur), findsNothing);
    expect(ids(tri.liste), ['v3']);
    await t.tap(find.text('Vérifier'));
    await images(t);
    expect(find.text('1 vidéo à supprimer'), findsOneWidget);
    // La relecture rappelle qu'elle n'a pas pu être vue.
    expect(find.textContaining('vous ne l’avez pas vue'), findsOneWidget);
    await t.tap(find.textContaining('Supprimer 1 vidéo'));
    await images(t);
    await t.tap(find.textContaining('continuer'));
    await images(t);
    expect(galerieVideos.demandes, [
      ['v3'],
    ]);
    expect(galeriePhotos.demandes, hasLength(1));
    await t.tap(find.textContaining('Voir la corbeille'));
    await images(t);
    expect(find.textContaining('vous ne l’avez pas vue'), findsOneWidget);
    await t.tap(find.byType(BackButton));
    await images(t);
    // Pas de nouvelle proposition après des vidéos.
    expect(find.textContaining('90,0\u00a0Mo'), findsOneWidget);

    // Garder depuis le lecteur, puis changer d'avis dans « Vos vidéos ».
    await t.tap(find.byType(Carte));
    await images(t);
    await t.tap(find.text('Garder'));
    await images(t);
    expect(ids(tri.gardees), ['v1']);
    await t.tap(find.byTooltip('Vos vidéos'));
    await images(t);
    expect(find.text('Vidéos gardées'), findsOneWidget);
    await t.drag(find.text('Dans la corbeille'), const Offset(0, -500));
    await images(t);
    await t.tap(
      find.byTooltip('Supprimer finalement la vidéo du 28 janvier 2026'),
    );
    await images(t);
    expect(ids(tri.liste), ['v1']);
    await t.drag(find.byType(CustomScrollView), const Offset(0, 900));
    await images(t);
    await t.tap(find.text('Continuer le tri'));
    await images(t);
    expect(find.textContaining('40,0\u00a0Mo'), findsOneWidget);
    await t.tap(find.byTooltip('Vos vidéos'));
    await images(t);
    await t.tap(find.byType(BackButton));
    await images(t);
    expect(find.textContaining('encore 2 à voir'), findsNothing);
  });

  testWidgets('refuser ramène aux photos', (t) async {
    telephone(t);
    galerieVideos.droit = Acces.refuse;
    ouvrir();
    await premiereSession();
    await t.pumpWidget(application(photos, tri));
    await images(t);
    await t.tap(find.byTooltip('Vos photos'));
    await images(t);
    for (var i = 0; i < 2; i++) {
      await t.tap(find.text('Ajouter mes vidéos'));
      await images(t);
    }
    expect(find.text('Vos vidéos ne sont pas accessibles'), findsOneWidget);
    await t.tap(find.text('Continuer avec les photos'));
    await images(t);
    expect(find.text('Vos photos'), findsOneWidget);
  });

  test('l’avertissement Google Photos cesse après une suppression', () async {
    await photos.demarrer();
    photos.choisir(photos.courante!, supprimer: true);
    galeriePhotos.accepte = false;
    await photos.supprimer(photos.liste);
    expect(photos.dejaSupprime, isFalse);
    galeriePhotos.accepte = true;
    await photos.supprimer(photos.liste);
    expect(photos.dejaSupprime, isTrue);
    ouvrir();
    await photos.demarrer();
    expect(photos.dejaSupprime, isTrue);
  });

  testWidgets('la politique de confidentialité se lit dans l’application', (
    t,
  ) async {
    telephone(t);
    ouvrir(); // dans la zone du test, dont l'horloge est simulée
    await photos.demarrer();
    await t.pumpWidget(application(photos, tri));
    await images(t);
    await t.tap(find.byTooltip('Vos photos'));
    await images(t);
    await t.scrollUntilVisible(find.text('Confidentialité'), 100);
    await t.pumpAndSettle();
    await t.tap(find.text('Confidentialité'));
    await images(t);
    expect(
      find.textContaining('ne demande pas l’accès à Inter'),
      findsOneWidget,
    );
    await t.scrollUntilVisible(find.textContaining('Google Photos'), 300);
  });

  test('« lecture impossible » survit à la fermeture', () async {
    await tri.demarrer();
    final v = tri.courante!;
    tri.noterLecture(v, reussie: false);
    tri.choisir(v, supprimer: true);
    await tri.supprimer(tri.liste);
    for (var i = 0; i < 2; i++) {
      ouvrir();
      await tri.demarrer();
      expect(tri.illisible(tri.corbeille.single), isTrue);
    }
    tri.noterLecture(tri.corbeille.single, reussie: true);
    await tri.reessayer();
    ouvrir();
    await tri.demarrer();
    expect(tri.illisible(tri.corbeille.single), isFalse);
  });

  test('durées', () {
    expect(duree(const Duration(seconds: 5)), '0:05');
    expect(duree(const Duration(seconds: 65)), '1:05');
    expect(duree(const Duration(hours: 1, minutes: 2, seconds: 5)), '1:02:05');
  });
}
