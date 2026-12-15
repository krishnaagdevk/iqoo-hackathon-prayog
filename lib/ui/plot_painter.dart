import 'dart:math';

import 'package:flutter/material.dart';

class PlotPainter extends CustomPainter {
  PlotPainter(this.values, this.colour);
  final List<double> values;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final v = values.length > 600 ? values.sublist(values.length - 600) : values;
    final lo = v.reduce(min), span = max(v.reduce(max) - lo, 1e-9);
    final path = Path();
    for (var i = 0; i < v.length; i++) {
      final x = size.width * i / (v.length - 1), y = size.height * (1 - (v[i] - lo) / span);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = colour
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(PlotPainter old) => true;
}

Widget plotBox(BuildContext context, List<double> values) => RepaintBoundary(
  child: SizedBox(
    height: 80,
    width: double.infinity,
    child: CustomPaint(painter: PlotPainter(values, Theme.of(context).colorScheme.primary)),
  ),
);
