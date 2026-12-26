import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:swipe_photos/ecrans/licences.dart';
import 'package:swipe_photos/langues/textes.dart';

import 'tri_test.dart' show telephone;

void main() {
  testWidgets('les licences des modèles, de LiteRT et de la police s’ouvrent', (
    t,
  ) async {
    telephone(t);
    await t.pumpWidget(
      const MaterialApp(
        locale: Locale('fr'),
        supportedLocales: [Locale('fr')],
        localizationsDelegates: [
          ChargeurTextes(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: EcranLicences(),
      ),
    );
    await t.pumpAndSettle();
    for (final (ligne, debut) in [
      ('Modèles d’image', 'Apache License'),
      ('LiteRT', 'Apache License'),
      ('Schibsted Grotesk', 'Copyright'),
    ]) {
      await t.tap(find.text(ligne));
      await t.pump();
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)),
      );
      await t.pumpAndSettle();
      expect(find.textContaining(debut), findsWidgets, reason: ligne);
      if (ligne == 'LiteRT') {
        await t.scrollUntilVisible(find.text('Abseil:'), 600, maxScrolls: 200);
      }
      expect(t.takeException(), isNull);
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
    }
  });
}
