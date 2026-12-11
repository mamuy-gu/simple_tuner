import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

const Color _inTuneColor = Color(0xFF4ADE80);
const Color _nearColor = Color(0xFFFBBF24);
const Color _farColor = Color(0xFFF87171);

/// Color of the needle and the readout for the current deviation.
Color gaugeStatusColor({
  required double cents,
  required bool isInTune,
  required bool hasSignal,
  required ColorScheme colorScheme,
}) {
  if (!hasSignal) {
    return colorScheme.onSurfaceVariant;
  }
  if (isInTune) {
    return _inTuneColor;
  }
  if (cents.abs() > 25) {
    return _farColor;
  }
  return _nearColor;
}

/// Arc gauge with a needle for the -50..+50 cents range.
class ArcNeedleGauge extends StatelessWidget {
  const new({
    required this.cents,
    required this.isInTune,
    required this.hasSignal,
    super.key,
  });

  /// Smoothed deviation, `null` when there is no signal.
  final double? cents;

  /// Whether the deviation is inside the in-tune window.
  final bool isInTune;

  /// Whether a pitch is currently detected.
  final bool hasSignal;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 230,
      child: LayoutBuilder(
        builder: (context, constraints) => CustomPaint(
          size: Size(constraints.maxWidth, constraints.maxHeight),
          painter: _ArcNeedleGaugePainter(
            cents: cents ?? 0,
            isInTune: isInTune,
            hasSignal: hasSignal,
            colorScheme: colorScheme,
          ),
        ),
      ),
    );
  }
}

final class _ArcNeedleGaugePainter extends CustomPainter {
  const new({
    required this.cents,
    required this.isInTune,
    required this.hasSignal,
    required this.colorScheme,
  });

  final double cents;
  final bool isInTune;
  final bool hasSignal;
  final ColorScheme colorScheme;

  @override
  void paint(Canvas canvas, Size size) {
    const startAngle = math.pi * 5 / 6;
    const sweepAngle = math.pi * 4 / 3;
    final center = Offset(size.width / 2, size.height * 0.60);
    final radius = math.min(size.width / 2, size.height * 0.60) * 0.78;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..color = colorScheme.onSurface.withValues(alpha: 0.08);
    canvas.drawArc(rect, startAngle, sweepAngle, false, trackPaint);

    const centerAngle = startAngle + sweepAngle / 2;
    const inTuneSweep = sweepAngle * (6 / 100);
    final inTunePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..color = _inTuneColor;
    canvas.drawArc(
      rect,
      centerAngle - inTuneSweep / 2,
      inTuneSweep,
      false,
      inTunePaint,
    );

    final tickColor = colorScheme.onSurfaceVariant.withValues(alpha: 0.5);
    for (var i = 0; i <= 10; i++) {
      final angle = startAngle + sweepAngle * (i / 10);
      final direction = Offset(math.cos(angle), math.sin(angle));
      final isMajor = i.isEven;
      final inner = center + direction * (radius - (isMajor ? 10 : 4));
      final outer = center + direction * (radius + 6);
      final tickPaint = Paint()
        ..color = tickColor
        ..strokeWidth = isMajor ? 2 : 1;
      canvas.drawLine(inner, outer, tickPaint);
    }

    final labelColor = colorScheme.onSurfaceVariant;
    for (final value in [-50, -25, 0, 25, 50]) {
      final angle = startAngle + sweepAngle * ((value + 50) / 100);
      final labelOffset = center + Offset(math.cos(angle), math.sin(angle)) * (radius + 20);
      final label = value == 0 ? '0' : '${value > 0 ? '+' : '−'}${value.abs().toInt()}';
      _paintLabel(canvas, label, labelOffset, labelColor);
    }

    final needleCents = cents.clamp(-50.0, 50.0).toDouble();
    final needleAngle = startAngle + sweepAngle * ((needleCents + 50) / 100);
    final needleDirection = Offset(
      math.cos(needleAngle),
      math.sin(needleAngle),
    );
    final needleColor = gaugeStatusColor(
      cents: needleCents,
      isInTune: isInTune,
      hasSignal: hasSignal,
      colorScheme: colorScheme,
    );
    final needleEnd = center + needleDirection * (radius * 0.88);
    final needlePaint = Paint()
      ..color = needleColor
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(center, needleEnd, needlePaint)
      ..drawCircle(center, 7, Paint()..color = needleColor);
  }

  void _paintLabel(
    Canvas canvas,
    String text,
    Offset offset,
    Color color,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      offset - Offset(painter.width / 2, painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _ArcNeedleGaugePainter oldDelegate) =>
      oldDelegate.cents != cents ||
      oldDelegate.isInTune != isInTune ||
      oldDelegate.hasSignal != hasSignal ||
      oldDelegate.colorScheme != colorScheme;
}
