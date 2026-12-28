/// Mesure le regroupement des photos semblables avec le code de l'application,
/// sur les paires de paires_semblables.py. Les photos ne vont jamais dans le
/// dépôt.
///
/// Depuis application/ :
///   cp ../ingenieur/simulation/mesure_semblables.dart test/mesure_tmp_test.dart
///   PAIRES=<sortie de paires_semblables.py> flutter test test/mesure_tmp_test.dart
/// puis effacer la copie. LARGE=1 mesure la règle large, celle des versions
/// 0.3.12 et avant. REGARDS=1 ajoute la proximité vue par le modèle
/// d'image, dans <sortie>/regards.csv (long).
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swipe_photos/semblables.dart';
import 'package:swipe_photos/vision.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('paires -> groupes', () async {
    final e = Platform.environment;
    final dossier = e['PAIRES']!;
    final vision = e['REGARDS'] == null ? null : await Vision.ouvrir();
    final paires = [
      for (final l in File('$dossier/paires.csv').readAsLinesSync())
        if (RegExp(r'^(\d+),(\d+),([01]),"?(.*?)"?,([rm])$').firstMatch(l)
            case final m?)
          (int.parse(m[1]!), int.parse(m[2]!), m[3] == '1', m[4]!, m[5]!),
    ];
    final signatures = <int, Signature>{};
    final regards = StringBuffer();
    for (final n in {
      for (final p in paires) ...[p.$1, p.$2],
    }) {
      final octets = File('$dossier/img/$n.jpg').readAsBytesSync();
      final codec = await ui.instantiateImageCodec(octets);
      final image = (await codec.getNextFrame()).image;
      final rgba = (await image.toByteData())!.buffer.asUint8List();
      signatures[n] = Signature.depuisRgba(image.width, image.height, rgba);
      if (vision != null) {
        final r = await vision.regarder(image.width, image.height, rgba);
        regards.writeln('$n,${r.vecteur.join(',')}');
      }
      image.dispose();
      codec.dispose();
    }
    if (vision != null) {
      File('$dossier/regards.csv').writeAsStringSync('$regards');
      vision.fermer();
    }
    final comptes = <String, List<int>>{};
    final sortie = StringBuffer();
    final duree = Stopwatch()..start();
    for (final (a, b, semblables, quoi, moitie) in paires) {
      final groupees = e['LARGE'] == null
          ? signatures[a]!.memeVue(signatures[b]!)
          : signatures[a]!.ressembleA(signatures[b]!);
      final cle = '${semblables ? 'semblables' : 'différentes'} | $quoi';
      final c = comptes['$cle | $moitie'] ??= [0, 0];
      c[0]++;
      if (groupees) c[1]++;
      sortie.writeln('$a,$b,${groupees ? 1 : 0}');
    }
    duree.stop();
    File('$dossier/groupees.csv').writeAsStringSync('$sortie');
    for (final k in comptes.keys.toList()..sort()) {
      final [n, g] = comptes[k]!;
      debugPrint(
        '$k : $g groupées sur $n (${(100 * g / n).toStringAsFixed(2)} %)',
      );
    }
    debugPrint('${duree.elapsedMicroseconds / paires.length} µs par paire');
  }, timeout: Timeout.none);
}
