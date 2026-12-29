import 'package:material_ui/material_ui.dart';

/// Circuit-board lines with round pads, running in from the right edge.
/// This is the Repair Link pattern: Home, sign up and the welcome pages.
class TracePainter extends CustomPainter {
  const TracePainter(this.color, {this.lines = 6});
  final Color color;
  final int lines;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.clipRect(Offset.zero & size);
    final w = size.width;
    for (var i = 0; i < lines; i++) {
      final y = 16.0 + i * 20;
      final bend = 34.0 + (i % 3) * 16;
      final end = Offset(w - 96 - (i.isEven ? 34 : 0) + i * 9, y + bend);
      canvas
        ..drawPath(
            Path()
              ..moveTo(w + 4, y)
              ..lineTo(w - 26 - i * 5, y)
              ..lineTo(w - 26 - i * 5 - bend, y + bend)
              ..lineTo(end.dx + 6, end.dy),
            line)
        ..drawCircle(end, 6, line);
    }
  }

  @override
  bool shouldRepaint(TracePainter old) => old.color != color || old.lines != lines;
}
