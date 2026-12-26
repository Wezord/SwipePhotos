/// Passe de vraies photos publiques dans les modèles d'image de l'application,
/// pour mesure_gouts.dart. Les photos ne vont jamais dans le dépôt.
///
/// Depuis application/ :
///   cp ../ingenieur/simulation/regards_coco.dart test/regards_coco_tmp_test.dart
///   COCO=<données>/val2017 SORTIE=<données>/regards.txt PART=0/1 \
///     flutter test test/regards_coco_tmp_test.dart
/// puis effacer la copie. PART=0/4 à 3/4 partage le travail en quatre.
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:swipe_photos/vision.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('photos -> regards', () async {
    final e = Platform.environment;
    final [part, parts] = e['PART']!.split('/').map(int.parse).toList();
    final fichiers = Directory(e['COCO']!).listSync().whereType<File>().toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    final vision = await Vision.ouvrir();
    final sortie = StringBuffer();
    final duree = Stopwatch();
    for (var i = part; i < fichiers.length; i += parts) {
      // 512 pixels, comme l'aperçu demandé au téléphone.
      final tampon = await ui.ImmutableBuffer.fromUint8List(
        fichiers[i].readAsBytesSync(),
      );
      final codec = await ui.instantiateImageCodecWithSize(
        tampon,
        getTargetSize: (l, h) => l >= h
            ? const ui.TargetImageSize(width: 512)
            : const ui.TargetImageSize(height: 512),
      );
      final image = (await codec.getNextFrame()).image;
      final rgba = (await image.toByteData())!.buffer.asUint8List();
      duree.start();
      final regard = await vision.regarder(image.width, image.height, rgba);
      duree.stop();
      final nom = fichiers[i].uri.pathSegments.last;
      sortie.writeln('${int.parse(nom.split('.').first)} ${regard.texte}');
      image.dispose();
      codec.dispose();
    }
    File('${e['SORTIE']}.$part').writeAsStringSync('$sortie');
    vision.fermer();
    // ignore: avoid_print
    print(
      '${duree.elapsedMilliseconds * parts / fichiers.length} ms par photo',
    );
  }, timeout: Timeout.none);
}
