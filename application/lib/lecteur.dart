import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import 'apparence.dart';
import 'galerie.dart';
import 'langues/textes.dart';
import 'symbole.dart';
import 'tri.dart';

// Cet écran reste sombre dans les deux thèmes.
const _neutre = Color(0xFF2A2C30);
const _ciel = Color(0xFF9CC3DC);

/// Ouvre [video] dans le lecteur. Avec [choisir], on peut décider sur place :
/// le lecteur se ferme d'abord, puis le choix est transmis.
Future<void> lireVideo(
  BuildContext context,
  Tri tri,
  Photo video, {
  void Function(bool supprimer)? choisir,
}) async {
  final choix = await Navigator.of(context).push(
    MaterialPageRoute<bool>(
      fullscreenDialog: true,
      builder: (_) => EcranLecteur(
        tri.galerie,
        video,
        octets: tri.poidsConnu(video),
        avecChoix: choisir != null,
        quandLue: (reussie) => tri.noterLecture(video, reussie: reussie),
      ),
    ),
  );
  if (choix != null && context.mounted) choisir?.call(choix);
}

/// Une vidéo en plein écran, lue depuis la galerie sans être copiée. Le son est
/// coupé au départ.
class EcranLecteur extends StatefulWidget {
  const EcranLecteur(
    this.galerie,
    this.video, {
    super.key,
    this.octets,
    this.avecChoix = false,
    this.quandLue,
  });

  final Galerie galerie;
  final Photo video;
  final int? octets;
  final bool avecChoix;

  /// Vrai quand la lecture commence, faux si elle échoue.
  final void Function(bool reussie)? quandLue;

  @override
  State<EcranLecteur> createState() => _EcranLecteurState();
}

class _EcranLecteurState extends State<EcranLecteur>
    with WidgetsBindingObserver {
  VideoPlayerController? _lecteur;
  bool _echec = false;
  bool _quittee = false;

  /// Une vidéo gardée en ligne ou abîmée peut ne jamais répondre.
  static const _attente = Duration(seconds: 20);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ouvrir();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lecteur?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _quittee = state != AppLifecycleState.resumed;
    if (_quittee) _lecteur?.pause();
  }

  Future<void> _ouvrir() async {
    VideoPlayerController? lecteur;
    try {
      final adresse = await widget.galerie.adresse(widget.video);
      if (adresse == null) throw StateError('vidéo introuvable');
      lecteur = VideoPlayerController.contentUri(adresse);
      await lecteur.initialize().timeout(_attente);
      if (!mounted) return await lecteur.dispose();
      setState(() => _lecteur = lecteur);
      lecteur.addListener(_surveiller);
      await lecteur.setVolume(0);
      // Prête alors que l'application est quittée : la personne lancera la
      // lecture à son retour.
      if (!_quittee) await _jouer(lecteur);
    } on Object catch (e) {
      debugPrint('Lecture impossible : $e');
      // Prévenir d'abord : si le lecteur du téléphone n'a pas pu être créé, sa
      // fermeture n'aboutit jamais.
      _echouer();
      if (_lecteur == null) await lecteur?.dispose();
    }
  }

  void _surveiller() {
    if (_lecteur?.value.hasError ?? false) _echouer();
  }

  void _echouer() {
    if (!mounted || _echec) return;
    setState(() => _echec = true);
    widget.quandLue?.call(false);
  }

  /// Une vidéo compte comme vue quand sa lecture démarre, pas avant.
  Future<void> _jouer(VideoPlayerController l) async {
    await l.play();
    if (mounted && !_echec) widget.quandLue?.call(true);
  }

  Future<void> _basculer(VideoPlayerController l) async {
    if (l.value.isPlaying) return l.pause();
    // À la fin, reprendre du début.
    if (l.value.position >= l.value.duration) await l.seekTo(Duration.zero);
    await _jouer(l);
  }

  Textes get t => Textes.de(context);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: fondPleinEcran,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.white,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titreVideo(t, widget.video, widget.octets),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          Text(t.jour(widget.video.date), style: const TextStyle(fontSize: 14)),
        ],
      ),
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(child: _contenu()),
          if (widget.avecChoix)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                spacing: 6,
                children: [
                  for (final supprimer in [true, false])
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: supprimer ? _neutre : _ciel,
                          foregroundColor: supprimer
                              ? Colors.white
                              : encreClaire,
                        ),
                        onPressed: () => Navigator.of(context).pop(supprimer),
                        icon: Marque(
                          supprimer: supprimer,
                          couleur: supprimer ? Colors.white : encreClaire,
                          fond: supprimer ? _neutre : _ciel,
                        ),
                        label: Text(supprimer ? t.supprimer : t.garder),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    ),
  );

  Widget _contenu() {
    final lecteur = _lecteur;
    if (_echec) return const Center(child: _Echec());
    if (lecteur == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return ValueListenableBuilder(
      valueListenable: lecteur,
      builder: (context, v, image) {
        final total = v.duration.inMilliseconds.toDouble();
        return Column(
          children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTap: () => _basculer(lecteur),
                child: Center(
                  child: AspectRatio(aspectRatio: v.aspectRatio, child: image),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    color: Colors.white,
                    onPressed: () => _basculer(lecteur),
                    icon: Icon(v.isPlaying ? Icons.pause : Icons.play_arrow),
                    tooltip: v.isPlaying ? t.pause : t.lire,
                  ),
                  Expanded(
                    child: Slider(
                      max: total,
                      value: v.position.inMilliseconds
                          .toDouble()
                          .clamp(0, total)
                          .toDouble(),
                      onChanged: (ms) =>
                          lecteur.seekTo(Duration(milliseconds: ms.round())),
                      semanticFormatterCallback: (ms) =>
                          duree(Duration(milliseconds: ms.round())),
                    ),
                  ),
                  Text(
                    '${duree(v.position)} / ${duree(v.duration)}',
                    style: const TextStyle(color: Colors.white),
                  ),
                  IconButton(
                    color: Colors.white,
                    onPressed: () => lecteur.setVolume(v.volume > 0 ? 0 : 1),
                    icon: Icon(
                      v.volume > 0 ? Icons.volume_up : Icons.volume_off,
                    ),
                    tooltip: v.volume > 0 ? t.couperSon : t.activerSon,
                  ),
                ],
              ),
            ),
          ],
        );
      },
      child: VideoPlayer(lecteur),
    );
  }
}

class _Echec extends StatelessWidget {
  const _Echec();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Text(
      Textes.de(context).lectureImpossible,
      textAlign: TextAlign.center,
      style: const TextStyle(color: Colors.white),
    ),
  );
}

/// Rappelle, avant une suppression, que des vidéos n'ont pas pu être vues.
class RappelIllisibles extends StatelessWidget {
  const RappelIllisibles(this.tri, this.lot, {super.key});

  final Tri tri;
  final List<Photo> lot;

  @override
  Widget build(BuildContext context) {
    final n = lot.where(tri.illisible).length;
    if (n == 0) return const SizedBox.shrink();
    return Text(
      Textes.de(context).videosPasVues(tri.media, n),
      textAlign: TextAlign.center,
      style: const TextStyle(fontWeight: FontWeight.w700),
    );
  }
}
