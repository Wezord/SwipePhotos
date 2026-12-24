import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'apparence.dart';
import 'ecrans/accueil.dart';
import 'ecrans/tri.dart';
import 'galerie.dart';
import 'memoire.dart';
import 'tri.dart';

void main() {
  // Les messages d'erreur peuvent citer une photo : rien dans le journal du
  // téléphone une fois l'application publiée.
  if (kReleaseMode) debugPrint = (_, {wrapWidth}) {};
  WidgetsFlutterBinding.ensureInitialized();
  runApp(Application(Tri(GalerieTelephone(), MemoireTelephone())));
}

class Application extends StatefulWidget {
  const Application(this.tri, {super.key});

  final Tri tri;

  @override
  State<Application> createState() => _ApplicationState();
}

class _ApplicationState extends State<Application> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.tri.demarrer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.tri.verifierAcces();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Swipe Photo',
    debugShowCheckedModeBanner: false,
    theme: theme(Brightness.light),
    darkTheme: theme(Brightness.dark),
    home: ListenableBuilder(
      listenable: widget.tri,
      builder: (context, _) => switch (widget.tri.etat) {
        Etat.demarrage => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        Etat.accueil => EcranAccueil(widget.tri),
        Etat.refus => EcranRefus(widget.tri),
        Etat.erreur => EcranErreur(widget.tri),
        Etat.pret => EcranTri(widget.tri),
      },
    ),
  );
}
