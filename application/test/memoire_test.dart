import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// Fournie avec shared_preferences, pour simuler la mémoire du téléphone.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:swipe_photos/memoire.dart';

void main() {
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  test('les choix écrits sont relus', () async {
    await MemoireTelephone().ecrire({'a': true, 'b': false});
    expect(await MemoireTelephone().lire(), {'a': true, 'b': false});
  });

  test('des choix illisibles font repartir de zéro', () async {
    for (final texte in ['pas du json', '[]', '{"a": 1}', '{"a": null}']) {
      await SharedPreferencesAsync().setString('choix_v1', texte);
      expect({...await MemoireTelephone().lire()}, isEmpty, reason: texte);
    }
  });
}
