import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swipe_photos/galerie.dart';
import 'package:swipe_photos/image_photo.dart';

import 'tri_test.dart' show FausseGalerie, photo, pixel;

class GalerieObservee extends FausseGalerie {
  GalerieObservee() : super([]);

  final lues = <int>[];

  @override
  Future<Uint8List?> miniature(Photo photo, int cotePx) async {
    lues.add(photo.modifiee);
    return pixel;
  }
}

void main() {
  testWidgets('une photo retouchée est rechargée à l’écran', (t) async {
    final galerie = GalerieObservee();
    Future<void> afficher(int modifiee) => t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ImagePhoto(galerie, photo(1, modifiee: modifiee), cote: 512),
      ),
    );
    await afficher(0);
    await afficher(0);
    expect(galerie.lues, [0]);
    await afficher(5);
    expect(galerie.lues, [0, 5]);
  });

  test('le cache des grandes images ne rend pas l’ancienne version', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const canal = MethodChannel('com.fluttercandies/photo_manager');
    final messager =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var lectures = 0;
    messager.setMockMethodCallHandler(
      canal,
      (appel) async => switch (appel.method) {
        'fetchEntityProperties' => {
          'id': '1',
          'type': 1,
          'width': 400,
          'height': 300,
        },
        'getThumb' => Uint8List.fromList([++lectures]),
        _ => null,
      },
    );
    addTearDown(() => messager.setMockMethodCallHandler(canal, null));
    final galerie = GalerieTelephone();
    expect(await galerie.miniature(photo(1), 1440), [1]);
    expect(await galerie.miniature(photo(1), 1440), [1]);
    expect(await galerie.miniature(photo(1, modifiee: 5), 1440), [2]);
  });
}
