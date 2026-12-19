import 'package:flutter/material.dart';

/// Slanted three-bar StripX brand logo matching the app and tray icons.
class StripXLogo extends StatelessWidget {
  final double size;

  const StripXLogo({super.key, this.size = 34});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size * (38 / 36), size),
      painter: const _StripXLogoPainter(),
    );
  }
}

class _StripXLogoPainter extends CustomPainter {
  const _StripXLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 38.0;
    final sy = size.height / 36.0;

    void drawBar(List<Offset> pts, Color color) {
      final path = Path()..moveTo(pts.first.dx * sx, pts.first.dy * sy);
      for (var i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx * sx, pts[i].dy * sy);
      }
      path.close();
      canvas.drawPath(path, Paint()..color = color);
    }

    drawBar(
      const [Offset(10, 2), Offset(38, 2), Offset(33, 11), Offset(5, 11)],
      const Color(0xFF579AFF),
    );
    drawBar(
      const [Offset(5, 13.5), Offset(33, 13.5), Offset(28, 22.5), Offset(0, 22.5)],
      const Color(0xFF317BFF),
    );
    drawBar(
      const [Offset(3, 25), Offset(28, 25), Offset(23, 34), Offset(0, 34)],
      const Color(0xFF185AFF),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
