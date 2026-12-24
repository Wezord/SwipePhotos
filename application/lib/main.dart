import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'apparence.dart';
import 'ecrans/accueil.dart';
import 'ecrans/videos.dart';
import 'galerie.dart';
import 'memoire.dart';
import 'tri.dart';
import 'videos.dart';

void main() {
  // Les messages d'erreur peuvent citer une photo : rien dans le journal du
  // téléphone une fois l'application publiée.
  if (kReleaseMode) debugPrint = (_, {wrapWidth}) {};
  WidgetsFlutterBinding.ensureInitialized();
  final photos = Tri(GalerieTelephone(), MemoireTelephone());
  final videos = Tri(
    GalerieTelephone(Media.video),
    MemoireTelephone('videos_'),
  );
  runApp(Application(photos, Videos(photos, videos)));
}

class Application extends StatefulWidget {
  const Application(this.tri, this.videos, {super.key});

  final Tri tri;
  final Videos videos;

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
  Widget build(BuildContext context) => MaterialApp(
    title: nomApplication,
    debugShowCheckedModeBanner: false,
    theme: theme(Brightness.light),
    darkTheme: theme(Brightness.dark),
    // Au-dessus de toutes les pages, pour qu'elles le trouvent.
    builder: (_, page) => AccesVideos(widget.videos, child: page!),
    home: EcranSelonEtat(widget.tri, accueil: EcranAccueil(widget.tri)),
  );
}
