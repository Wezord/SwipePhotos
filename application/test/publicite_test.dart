import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:swipe_photos/publicite.dart';
import 'package:swipe_photos/tri.dart';

import 'tri_test.dart';

class FausseAnnonce implements Annonce {
  bool liberee = false;
  @override
  Widget get vue =>
      const SizedBox(width: 320, height: 50, child: Text('ANNONCE'));
  @override
  void liberer() => liberee = true;
}

class FausseRegie implements Regie {
  bool enLigne = true, accepte = true, exige = true;
  final appels = <String>[];
  final annonce = FausseAnnonce();

  @override
  Future<void> actualiser() async {
    appels.add('actualiser');
    if (!enLigne) throw StateError('sans réseau');
  }

  @override
  Future<void> demanderAccord() async => appels.add('accord');
  @override
  Future<bool> annoncesPermises() async => accepte;
  @override
  Future<bool> choixModifiable() async => exige;
  @override
  Future<void> modifierChoix() async => appels.add('modifier');
  @override
  Future<Annonce?> charger() async {
    appels.add('charger');
    return annonce;
  }
}

void main() {
  late FausseRegie regie;
  late Publicite publicite;
  setUp(() => publicite = Publicite(regie = FausseRegie()));

  test('l’accord vient avant l’annonce', () async {
    expect(await publicite.pourEcranDeFin(() => true), isNotNull);
    expect(regie.appels, ['actualiser', 'accord', 'charger']);
  });

  test('après un refus, aucune annonce n’est demandée', () async {
    regie.accepte = false;
    expect(await publicite.pourEcranDeFin(() => true), isNull);
    expect(regie.appels, isNot(contains('charger')));
  });

  test(
    'sans réseau, ni fenêtre ni annonce, et un nouvel essai ensuite',
    () async {
      regie.enLigne = false;
      expect(await publicite.pourEcranDeFin(() => true), isNull);
      expect(await publicite.modifierChoix(), ChoixPublicite.impossible);
      expect(regie.appels, ['actualiser', 'actualiser']);
      regie.enLigne = true;
      expect(await publicite.modifierChoix(), ChoixPublicite.ouvert);
    },
  );

  test('écran de fin déjà quitté : pas de fenêtre', () async {
    expect(await publicite.pourEcranDeFin(() => false), isNull);
    expect(regie.appels, ['actualiser']);
  });

  test('là où aucun accord n’est exigé, rien à modifier', () async {
    regie.exige = false;
    expect(await publicite.modifierChoix(), ChoixPublicite.inutile);
  });

  group('accord enregistré', () {
    // Google porte le numéro 755.
    final google = '${'0' * 754}1', personne = '0' * 800;
    bool juger({
      int? rgpd = 1,
      String buts = '11111111111',
      String interets = '',
      String? partenaires,
      String partenairesInterets = '',
    }) => accordSuffisant(
      rgpd: rgpd,
      buts: buts,
      interets: interets,
      partenaires: partenaires ?? google,
      partenairesInterets: partenairesInterets,
    );

    test('tout accepté', () => expect(juger(), isTrue));
    // Les valeurs relevées sur le téléphone simulé après « Ne pas accepter ».
    test(
      'tout refusé',
      () => expect(
        juger(
          buts: '00000000000',
          interets: '01000011111',
          partenaires: personne,
          partenairesInterets: google,
        ),
        isFalse,
      ),
    );
    test('Google refusé', () => expect(juger(partenaires: personne), isFalse));
    test('stockage accepté, le reste par intérêt légitime', () {
      const buts = '10000000000', interets = '01000011111';
      expect(juger(buts: buts, interets: interets), isFalse);
      expect(
        juger(buts: buts, interets: interets, partenairesInterets: google),
        isTrue,
      );
    });
    test('rien d’enregistré', () {
      expect(juger(buts: '', partenaires: ''), isFalse);
      expect(juger(rgpd: null, buts: '', partenaires: ''), isTrue);
    });
  });

  testWidgets('seulement sur l’écran de fin, loin des boutons', (t) async {
    telephone(t);
    final photos = Tri(FausseGalerie([photo(1), photo(2)]), FausseMemoire());
    await photos.demarrer();
    await t.pumpWidget(application(photos, null, null, publicite));
    await images(t);
    await t.tap(find.text('Supprimer'));
    await images(t);
    await t.tap(find.text('Vérifier'));
    await images(t);
    await t.tap(find.textContaining('Supprimer 1 photo'));
    await images(t);
    expect(regie.appels, isEmpty); // rien avant l'écran de fin
    await t.tap(find.textContaining('continuer'));
    await images(t);
    expect(find.text('Publicité'), findsOneWidget);
    final haut = t.getTopLeft(find.text('ANNONCE')).dy;
    for (final bouton in [
      'Continuer',
      'Voir la corbeille ou reprendre une photo',
      'Ajouter mes vidéos',
    ]) {
      expect(haut - t.getBottomLeft(find.text(bouton)).dy, greaterThan(48));
    }
    await t.tap(find.text('Continuer'));
    await images(t);
    expect(find.text('ANNONCE'), findsNothing);
    expect(regie.annonce.liberee, isTrue);
  });

  testWidgets('sans annonce, l’écran de fin reste vide en bas', (t) async {
    telephone(t);
    regie.accepte = false;
    final photos = Tri(FausseGalerie([photo(1)]), FausseMemoire());
    await photos.demarrer();
    await t.pumpWidget(application(photos, null, null, publicite));
    await images(t);
    await t.tap(find.text('Supprimer'));
    await images(t);
    await t.tap(find.text('Vérifier et supprimer'));
    await images(t);
    await t.tap(find.textContaining('Supprimer 1 photo'));
    await images(t);
    await t.tap(find.textContaining('continuer'));
    await images(t);
    expect(find.text('Continuer'), findsOneWidget);
    expect(find.text('Publicité').hitTestable(), findsNothing);
  });

  testWidgets('« Choix de publicité » rouvre la fenêtre ou explique', (
    t,
  ) async {
    telephone(t);
    final photos = Tri(FausseGalerie([photo(1)]), FausseMemoire());
    await photos.demarrer();
    await t.pumpWidget(application(photos, null, null, publicite));
    await images(t);
    await t.tap(find.byTooltip('Vos photos'));
    await images(t);
    await t.tap(find.text('Choix de publicité'));
    await images(t);
    expect(regie.appels, contains('modifier'));
    regie.exige = false;
    await t.tap(find.text('Choix de publicité'));
    await images(t);
    expect(find.textContaining('Aucun accord'), findsOneWidget);
  });
}
