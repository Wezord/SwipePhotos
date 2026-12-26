import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'apparence.dart';
import 'ecrans/accueil.dart';
import 'ecrans/videos.dart';
import 'galerie.dart';
import 'langue.dart';
import 'langues/textes.dart';
import 'memoire.dart';
import 'publicite.dart';
import 'publicite_google.dart';
import 'tri.dart';
import 'videos.dart';

Future<void> main() async {
  // Les messages d'erreur peuvent citer une photo : rien dans le journal du
  // téléphone une fois l'application publiée.
  if (kReleaseMode) debugPrint = (_, {wrapWidth}) {};
  WidgetsFlutterBinding.ensureInitialized();
  final photos = Tri(GalerieTelephone(), MemoireTelephone());
  final videos = Tri(
    GalerieTelephone(Media.video),
    MemoireTelephone('videos_'),
  );
  final langue = Langue.telephone();
  // Avant le premier écran, pour ne pas l'afficher dans une autre langue.
  await langue.demarrer();
  runApp(
    Application(
      photos,
      Videos(photos, videos),
      langue,
      publicite: Publicite(RegieGoogle()),
    ),
  );
}

class Application extends StatefulWidget {
  const Application(
    this.tri,
    this.videos,
    this.langue, {
    super.key,
    this.publicite,
  });

  final Tri tri;
  final Videos videos;
  final Langue langue;

  /// Nulle : aucune annonce.
  final Publicite? publicite;

  @override
  State<Application> createState() => _ApplicationState();
}

class _ApplicationState extends State<Application> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _demarrer();
  }

  Future<void> _demarrer() async {
    await widget.tri.demarrer();
    await widget.videos.demarrer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    widget.tri.verifierAcces();
    widget.videos.tri.verifierAcces();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.langue,
    builder: (context, _) => MaterialApp(
      title: nomApplication,
      debugShowCheckedModeBanner: false,
      locale: widget.langue.locale,
      // La première sert aux téléphones réglés dans une langue que l'on n'a pas.
      supportedLocales: {
        Locale(langueParDefaut.code),
        for (final l in langues) Locale(l.code),
      },
      localizationsDelegates: const [
        ChargeurTextes(),
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      // Au-dessus de toutes les pages, pour qu'elles le trouvent.
      builder: (_, page) => AccesLangue(
        widget.langue,
        child: AccesPublicite(
          widget.publicite,
          child: AccesVideos(widget.videos, child: page!),
        ),
      ),
      home: EcranSelonEtat(widget.tri, accueil: EcranAccueil(widget.tri)),
    ),
  );
}
