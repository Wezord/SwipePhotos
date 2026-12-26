import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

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

/// Une croix ou une coche.
class Trait extends CustomPainter {
  const Trait({required this.croix, required this.couleur});

  final bool croix;
  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final chemin = croix
        ? (Path()
            ..moveTo(5.5, 5.5)
            ..lineTo(18.5, 18.5)
            ..moveTo(18.5, 5.5)
            ..lineTo(5.5, 18.5))
        : (Path()
            ..moveTo(4, 12.5)
            ..lineTo(9.8, 18.2)
            ..lineTo(20, 6.5));
    canvas.drawPath(
      chemin,
      Paint()
        ..color = couleur
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(Trait a) => a.croix != croix || a.couleur != couleur;
}

/// Sur la photo pendant le geste : elle s'assombrit vers la corbeille, ou reste
/// claire avec une coche.
class Verdict extends StatelessWidget {
  const Verdict({super.key, required this.supprimer, required this.avance});

  final bool supprimer;

  /// De 0 à 1.
  final double avance;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: supprimer
        ? Color.fromRGBO(16, 17, 19, .72 * avance)
        : Colors.transparent,
    child: Center(
      child: Opacity(
        opacity: avance,
        child: supprimer
            ? const Symbole(
                taille: 92,
                couleur: Colors.white,
                fond: Color(0xFF26282B),
              )
            : const DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: SizedBox.square(
                    dimension: 52,
                    child: CustomPaint(
                      painter: Trait(croix: false, couleur: Color(0xFF17181A)),
                    ),
                  ),
                ),
              ),
      ),
    ),
  );
}
