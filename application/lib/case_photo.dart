import 'package:material_ui/material_ui.dart';

import 'apparence.dart';
import 'galerie.dart';
import 'image_photo.dart';
import 'langues/textes.dart';

const grillePhotos = SliverGridDelegateWithFixedCrossAxisCount(
  crossAxisCount: 2,
  childAspectRatio: 3 / 4,
  mainAxisSpacing: 8,
  crossAxisSpacing: 8,
);

/// Une photo entière dans une grille, avec un bouton dans le coin.
class CasePhoto extends StatelessWidget {
  const CasePhoto({
    super.key,
    required this.galerie,
    required this.photo,
    this.icone,
    required this.action,
    required this.quandTouchee,
    this.active = true,
    this.entouree = false,
    this.quandAffichee,
    this.octets,
    this.quandOuverte,
    this.mot,
    this.coin,
  });

  final Galerie galerie;
  final Photo photo;
  final Widget? icone;
  final String action;
  final VoidCallback quandTouchee;
  final bool active;
  final bool entouree;
  final VoidCallback? quandAffichee;

  /// Affichés sur une vidéo.
  final int? octets;

  /// À la place de l'agrandissement, pour une vidéo.
  final VoidCallback? quandOuverte;

  /// Écrit à côté de l'icône.
  final String? mot;

  /// Un petit signe en haut à droite, corbeille ou dossier : ce que devient la
  /// photo. Elle reste claire, il faut encore bien la voir.
  final Widget? coin;

  static final _style = IconButton.styleFrom(
    backgroundColor: Colors.white,
    foregroundColor: const Color(0xFF17181A),
    disabledBackgroundColor: Colors.white,
    disabledForegroundColor: const Color(0xFF595D63),
    minimumSize: const Size(48, 48),
  );

  @override
  Widget build(BuildContext context) {
    final t = Textes.de(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: entouree ? tourGardee(context) : Colors.transparent,
          width: 3,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            button: true,
            label: photo.estVideo
                ? t.lireDu(photo.date)
                : t.agrandirDu(photo.date),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: !active
                  ? null
                  : quandOuverte ?? () => agrandir(context, galerie, photo),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ImagePhoto(
                      galerie,
                      photo,
                      cote: 512,
                      quandAffichee: quandAffichee,
                    ),
                    if (photo.duree case final d?)
                      SignesVideo(d, octets: octets, enHaut: mot != null),
                  ],
                ),
              ),
            ),
          ),
          if (coin case final coin?)
            Positioned(
              right: 8,
              top: 8,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: IconTheme(
                      data: const IconThemeData(color: encreClaire, size: 18),
                      child: coin,
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            left: 2,
            right: 2,
            bottom: 2,
            // Toute la largeur au besoin, si le texte est très agrandi.
            child: Align(
              alignment: Alignment.centerRight,
              heightFactor: 1,
              child: switch (mot) {
                null => IconButton(
                  style: _style,
                  tooltip: action,
                  onPressed: active ? quandTouchee : null,
                  icon: icone ?? const SizedBox.shrink(),
                ),
                final mot => Tooltip(
                  message: action,
                  child: TextButton.icon(
                    style: _style.copyWith(
                      padding: const WidgetStatePropertyAll(
                        EdgeInsets.symmetric(horizontal: 12),
                      ),
                    ),
                    onPressed: active ? quandTouchee : null,
                    icon: icone,
                    label: Text(mot),
                  ),
                ),
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Prévient une fois, quand la fin d'une liste a été atteinte (ou tout de
/// suite si elle tient à l'écran).
class JusquAuBout extends StatefulWidget {
  const JusquAuBout({super.key, required this.quandVu, required this.child});

  final VoidCallback quandVu;
  final Widget child;

  @override
  State<JusquAuBout> createState() => _JusquAuBoutState();
}

class _JusquAuBoutState extends State<JusquAuBout> {
  bool _vu = false;

  bool _regarder(ScrollMetrics m) {
    if (!_vu && m.axis == Axis.vertical && m.extentAfter < 24) {
      _vu = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.quandVu();
      });
    }
    return false;
  }

  // Deux écoutes : la première voit une liste qui tient à l'écran, donc jamais
  // défilée ; la seconde suit le défilement.
  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (n) => _regarder(n.metrics),
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) => _regarder(n.metrics),
          child: widget.child,
        ),
      );
}
