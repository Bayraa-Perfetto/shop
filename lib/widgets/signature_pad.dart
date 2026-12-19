import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Гараар гарын үсэг зурах самбарын удирдлага.
class SignatureController extends ChangeNotifier {
  final List<List<Offset>> strokes = [];
  Size size = const Size(300, 160);

  bool get isEmpty => strokes.every((s) => s.length < 3) || strokes.isEmpty;

  void start(Offset p) {
    strokes.add([p]);
    notifyListeners();
  }

  void add(Offset p) {
    if (strokes.isEmpty) return;
    strokes.last.add(p);
    notifyListeners();
  }

  void clear() {
    strokes.clear();
    notifyListeners();
  }

  static const _ink = Color(0xFF1A237E);
  static final _stroke = Paint()
    ..color = _ink
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;
  static final _dot = Paint()
    ..color = _ink
    ..style = PaintingStyle.fill;

  void paintOn(Canvas canvas) {
    for (final s in strokes) {
      if (s.length == 1) {
        canvas.drawCircle(s.first, 1.5, _dot);
        continue;
      }
      final path = Path()..moveTo(s.first.dx, s.first.dy);
      for (final p in s.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, _stroke);
    }
  }

  /// PNG байт болгон хувиргана (өгөгдлийн санд хадгалахад). 2x нягтралтай.
  Future<Uint8List> toPng() async {
    const scale = 2.0;
    final w = (size.width * scale).round();
    final h = (size.height * scale).round();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
        Paint()..color = Colors.white);
    canvas.scale(scale);
    paintOn(canvas);
    final img = await recorder.endRecording().toImage(w, h);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }
}

class SignaturePad extends StatelessWidget {
  final SignatureController controller;
  final double height;
  const SignaturePad({super.key, required this.controller, this.height = 160});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade400),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: LayoutBuilder(builder: (context, c) {
          controller.size = Size(c.maxWidth, c.maxHeight);
          return GestureDetector(
            onPanStart: (d) => controller.start(d.localPosition),
            onPanUpdate: (d) => controller.add(d.localPosition),
            child: AnimatedBuilder(
              animation: controller,
              builder: (_, __) => CustomPaint(
                painter: _Painter(controller),
                size: Size.infinite,
                child: controller.strokes.isEmpty
                    ? const Center(
                        child: Text('Энд гарын үсгээ зурна уу',
                            style: TextStyle(color: Colors.grey)))
                    : null,
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _Painter extends CustomPainter {
  final SignatureController c;
  _Painter(this.c) : super(repaint: c);
  @override
  void paint(Canvas canvas, Size size) => c.paintOn(canvas);
  @override
  bool shouldRepaint(covariant _Painter old) => true;
}
