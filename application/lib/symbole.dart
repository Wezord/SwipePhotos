import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'apparence.dart';

/// Le symbole de l'application, celui de l'icône : une photo tombe dans la
/// corbeille. La corbeille seule veut dire « supprimer ».
class Symbole extends StatelessWidget {
  const Symbole({
    super.key,
    this.taille = 24,
    required this.couleur,
    required this.fond,
    this.photo = false,
  });

  final double taille;
  final Color couleur;

  /// Ce qui se voit entre les nervures.
  final Color fond;
  final bool photo;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: taille,
    child: CustomPaint(painter: _Corbeille(couleur, fond, photo)),
  );
}

class _Corbeille extends CustomPainter {
  const _Corbeille(this.couleur, this.fond, this.photo);

  final Color couleur;
  final Color fond;
  final bool photo;

  // Le dessin de design/google-play/icone.svg.
  @override
  void paint(Canvas canvas, Size size) {
    // Le carré du dessin qui remplit la place.
    final (x, y, cote) = photo ? (18.0, 15.0, 72.0) : (30.0, 41.75, 48.0);
    canvas
      ..scale(size.width / cote)
      ..translate(-x, -y);
    if (photo) _photo(canvas);
    final plein = Paint()..color = couleur;
    canvas
      ..drawRRect(
        RRect.fromLTRBR(31, 46, 77, 52, const Radius.circular(3)),
        plein,
      )
      ..drawPath(
        Path()
          ..moveTo(36, 55)
          ..lineTo(72, 55)
          ..lineTo(69.3, 82)
          ..quadraticBezierTo(69, 85.5, 65.5, 85.5)
          ..lineTo(42.5, 85.5)
          ..quadraticBezierTo(39, 85.5, 38.7, 82)
          ..close(),
        plein,
      );
    final nervure = Paint()
      ..color = fond
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final (haut, bas) in [(46.0, 47.0), (54.0, 54.0), (62.0, 61.0)]) {
      canvas.drawLine(Offset(haut, 61.5), Offset(bas, 78.5), nervure);
    }
  }

  /// Inclinée, le bas caché par le bord de la corbeille.
  void _photo(Canvas canvas) {
    void colline(Color c, List<Offset> points) =>
        canvas.drawPath(Path()..addPolygon(points, true), Paint()..color = c);
    canvas
      ..save()
      ..clipRect(const Rect.fromLTRB(0, 0, 108, 49))
      ..translate(53.5, 39)
      ..rotate(-10 * math.pi / 180)
      ..drawRRect(
        RRect.fromLTRBR(-16, -20, 16, 24, const Radius.circular(2)),
        Paint()..color = couleur,
      )
      ..drawRect(
        const Rect.fromLTRB(-12.5, -16.5, 12.5, 22),
        Paint()..color = const Color(0xFF9CC3DC),
      )
      ..drawCircle(
        const Offset(5.5, -9.5),
        3.2,
        Paint()..color = const Color(0xFFF0BD4F),
      );
    colline(const Color(0xFF7DAB8B), const [
      Offset(-12.5, 5),
      Offset(-4, -5),
      Offset(5, 6),
      Offset(5, 22),
      Offset(-12.5, 22),
    ]);
    colline(const Color(0xFF5F9272), const [
      Offset(-12.5, 12),
      Offset(-3, 8),
      Offset(7, -1),
      Offset(12.5, 4.5),
      Offset(12.5, 22),
      Offset(-12.5, 22),
    ]);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Corbeille a) =>
      a.couleur != couleur || a.fond != fond || a.photo != photo;
}

/// Une petite marque fixe, pour les boutons et les grilles : la corbeille, ou
/// la coche.
class Marque extends StatelessWidget {
  const Marque({
    super.key,
    required this.supprimer,
    required this.couleur,
    required this.fond,
    this.taille = 22,
  });

  final bool supprimer;
  final Color couleur;
  final Color fond;
  final double taille;

  @override
  Widget build(BuildContext context) => supprimer
      ? Symbole(taille: taille, couleur: couleur, fond: fond)
      : SizedBox.square(
          dimension: taille,
          child: CustomPaint(painter: Coche(couleur)),
        );
}

class Coche extends CustomPainter {
  const Coche(this.couleur);
  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    canvas.drawPath(
      Path()
        ..moveTo(4, 12.5)
        ..lineTo(9.8, 18.2)
        ..lineTo(20, 6.5),
      _trait(couleur, 2.8),
    );
  }

  @override
  bool shouldRepaint(Coche a) => a.couleur != couleur;
}

Paint _trait(Color couleur, double epaisseur) => Paint()
  ..color = couleur
  ..style = PaintingStyle.stroke
  ..strokeWidth = epaisseur
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// Une photo écartée s'assombrit sous une corbeille blanche. Une photo gardée
/// reste claire, avec une coche. Le même signe pendant le geste et après.
class Verdict extends StatelessWidget {
  const Verdict({
    super.key,
    required this.supprimer,
    this.avance = 1,
    this.taille = 92,
    this.dossier = false,
  });

  final bool supprimer;

  /// De 0 à 1.
  final double avance;
  final double taille;

  /// Un dossier à la place de la coche : la photo ira dedans.
  final bool dossier;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: supprimer
        ? Color.fromRGBO(16, 17, 19, .72 * avance)
        : Colors.transparent,
    child: Center(
      child: Opacity(
        opacity: avance,
        child: supprimer
            ? Symbole(
                taille: taille,
                couleur: Colors.white,
                fond: const Color(0xFF26282B),
              )
            : DecoratedBox(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: EdgeInsets.all(taille * .22),
                  child: SizedBox.square(
                    dimension: taille * .56,
                    child: dossier
                        ? const CustomPaint(
                            painter: _Icone(
                              Dessin.dossier,
                              encreClaire,
                              Colors.white,
                            ),
                          )
                        : const CustomPaint(painter: Coche(encreClaire)),
                  ),
                ),
              ),
      ),
    ),
  );
}

/// Les icônes de design/icones, de la même main que la corbeille.
enum Dessin {
  vosPhotos,
  annuler,
  passer,
  retour,
  suite,
  dossier,
  nouveau,
  agrandir,
  melanger,
  periode,
}

/// Prend la taille et la couleur du bouton qui la porte, comme [Icon].
class Icone extends StatelessWidget {
  const Icone(this.dessin, {super.key, this.taille});
  final Dessin dessin;
  final double? taille;

  @override
  Widget build(BuildContext context) {
    final style = IconTheme.of(context);
    return SizedBox.square(
      dimension: taille ?? style.size ?? 24,
      child: CustomPaint(
        painter: _Icone(
          dessin,
          style.color ?? encreClaire,
          Theme.of(context).colorScheme.surface,
        ),
      ),
    );
  }
}

class _Icone extends CustomPainter {
  const _Icone(this.dessin, this.couleur, this.fond);
  final Dessin dessin;
  final Color couleur;
  final Color fond;

  static const _rond = Radius.circular(1.5);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final plein = Paint()..color = couleur;
    final trait = _trait(couleur, 2.6);
    void ligne(List<Offset> points) =>
        canvas.drawPath(Path()..addPolygon(points, false), trait);
    switch (dessin) {
      case Dessin.vosPhotos:
        canvas
          ..drawPath(
            Path()
              ..moveTo(8.5, 3.6)
              ..lineTo(19.3, 5.5)
              ..arcToPoint(const Offset(20.5, 7.2), radius: _rond)
              ..lineTo(19.6, 12.5),
            _trait(couleur, 2.4),
          )
          ..drawRRect(RRect.fromLTRBR(3, 8, 17, 20, _rond), plein)
          ..drawPath(
            Path()..addPolygon(const [
              Offset(5.5, 17),
              Offset(8.7, 13.2),
              Offset(11, 15.6),
              Offset(12.4, 14.2),
              Offset(14.6, 17),
            ], false),
            _trait(fond, 1.7),
          );
      case Dessin.annuler:
        ligne(const [Offset(8.5, 4.5), Offset(4, 9), Offset(8.5, 13.5)]);
        canvas.drawPath(
          Path()
            ..moveTo(4.5, 9)
            ..lineTo(14.2, 9)
            ..arcToPoint(
              const Offset(14.2, 19.6),
              radius: const Radius.circular(5.3),
            )
            ..lineTo(9, 19.6),
          trait,
        );
      case Dessin.passer:
        ligne(const [Offset(4, 5), Offset(11, 12), Offset(4, 19)]);
        ligne(const [Offset(13, 5), Offset(20, 12), Offset(13, 19)]);
      case Dessin.retour:
        ligne(const [Offset(15, 5), Offset(8, 12), Offset(15, 19)]);
      case Dessin.suite:
        ligne(const [Offset(9, 5), Offset(16, 12), Offset(9, 19)]);
      case Dessin.dossier:
        canvas
          ..drawPath(
            Path()
              ..moveTo(4.5, 4)
              ..lineTo(9.2, 4)
              ..lineTo(11.5, 6.5)
              ..lineTo(19.5, 6.5)
              ..arcToPoint(const Offset(21, 8), radius: _rond)
              ..lineTo(21, 8.6)
              ..lineTo(3, 8.6)
              ..lineTo(3, 5.5)
              ..arcToPoint(const Offset(4.5, 4), radius: _rond)
              ..close(),
            plein,
          )
          ..drawRRect(
            RRect.fromLTRBAndCorners(
              3,
              10.9,
              21,
              20,
              bottomLeft: _rond,
              bottomRight: _rond,
            ),
            plein,
          );
      case Dessin.nouveau:
        ligne(const [Offset(12, 4.5), Offset(12, 19.5)]);
        ligne(const [Offset(4.5, 12), Offset(19.5, 12)]);
      case Dessin.agrandir:
        ligne(const [Offset(14, 4), Offset(20, 4), Offset(20, 10)]);
        ligne(const [Offset(10, 20), Offset(4, 20), Offset(4, 14)]);
        ligne(const [Offset(20, 4), Offset(14, 10)]);
        ligne(const [Offset(4, 20), Offset(10, 14)]);
      case Dessin.melanger:
        ligne(const [
          Offset(3, 7),
          Offset(7, 7),
          Offset(15, 17),
          Offset(20, 17),
        ]);
        ligne(const [Offset(17, 13.8), Offset(20.4, 17), Offset(17, 20.2)]);
        ligne(const [Offset(3, 17), Offset(7, 17), Offset(8.6, 15)]);
        ligne(const [Offset(13.4, 9), Offset(15, 7), Offset(20, 7)]);
        ligne(const [Offset(17, 3.8), Offset(20.4, 7), Offset(17, 10.2)]);
      case Dessin.periode:
        canvas
          ..drawRRect(
            RRect.fromLTRBAndCorners(
              3,
              5,
              21,
              9.6,
              topLeft: _rond,
              topRight: _rond,
            ),
            plein,
          )
          ..drawRRect(
            RRect.fromLTRBR(4.2, 6.2, 19.8, 19.8, _rond),
            _trait(couleur, 2.4),
          );
        ligne(const [Offset(8, 3.4), Offset(8, 6)]);
        ligne(const [Offset(16, 3.4), Offset(16, 6)]);
    }
  }

  @override
  bool shouldRepaint(_Icone a) =>
      a.dessin != dessin || a.couleur != couleur || a.fond != fond;
}
