import 'dart:math';

import 'package:flutter/material.dart';

class PlotPainter extends CustomPainter {
  PlotPainter(
    this.values,
    this.colour, {
    this.fit = const [],
    this.fitColour = const Color(0xFF1E242B),
  });
  final List<double> values;
  final List<double> fit; // a fitted line over the same points, drawn on top
  final Color colour, fitColour;

  Path _path(List<double> v, double lo, double span, Size size) {
    final path = Path();
    for (var i = 0; i < v.length; i++) {
      final x = size.width * i / max(v.length - 1, 1),
          y = size.height * (1 - (v[i] - lo) / span);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final v = values.length > 600
        ? values.sublist(values.length - 600)
        : values;
    final all = [...v, if (fit.length == v.length) ...fit];
    final lo = all.reduce(min), span = max(all.reduce(max) - lo, 1e-9);
    Paint line(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    canvas.drawPath(_path(v, lo, span, size), line(colour, 2));
    if (fit.length == v.length) {
      canvas.drawPath(_path(fit, lo, span, size), line(fitColour, 1.5));
    }
  }

  @override
  bool shouldRepaint(PlotPainter old) => true;
}

/// A plot with a unit on each axis. [fit] is drawn as a second line when given.
Widget plotBox(
  BuildContext context,
  List<double> values, {
  String xLabel = '',
  String yLabel = '',
  List<double> fit = const [],
}) => RepaintBoundary(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (yLabel.isNotEmpty)
        Text(yLabel, style: Theme.of(context).textTheme.bodySmall),
      SizedBox(
        height: 80,
        width: double.infinity,
        child: CustomPaint(
          painter: PlotPainter(
            values,
            Theme.of(context).colorScheme.primary,
            fit: fit,
            fitColour: Theme.of(context).colorScheme.secondary,
          ),
        ),
      ),
      if (xLabel.isNotEmpty)
        Align(
          alignment: Alignment.centerRight,
          child: Text(xLabel, style: Theme.of(context).textTheme.bodySmall),
        ),
    ],
  ),
);
