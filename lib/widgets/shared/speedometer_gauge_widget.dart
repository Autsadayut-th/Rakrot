import 'dart:math';
import 'package:flutter/material.dart';

class SpeedometerGaugeWidget extends StatelessWidget {
  final double currentVal;
  final double maxVal;
  final String title;
  final String unit;

  const SpeedometerGaugeWidget({
    super.key,
    required this.currentVal,
    required this.maxVal,
    this.title = 'สถานะเช็คระยะ',
    this.unit = 'กม.',
  });

  @override
  Widget build(BuildContext context) {
    final double percent =
        (maxVal > 0 ? (currentVal / maxVal) : 0.0).clamp(0.0, 1.0);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(Icons.speed,
                    color: Theme.of(context).colorScheme.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(title,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15))),
                const SizedBox(width: 8),
                Text(
                  '${(percent * 100).toStringAsFixed(0)}%',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 132,
              width: 180,
              child: CustomPaint(
                painter: _GaugePainter(percent: percent, isDark: isDark),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${currentVal.toInt()} / ${maxVal.toInt()}',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        Text(
                          unit,
                          style: TextStyle(
                              fontSize: 11,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double percent;
  final bool isDark;

  _GaugePainter({required this.percent, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.65);
    final radius = min(size.width * 0.42, size.height * 0.56);

    const startAngle = pi * 0.85;
    const sweepAngle = pi * 1.3;

    // Background track
    final bgPaint = Paint()
      ..color = isDark ? const Color(0xFF384D67) : const Color(0xFFD9E5EE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      bgPaint,
    );

    // Active progress arc with gradient
    final activePaint = Paint()
      ..shader = SweepGradient(
        transform: const GradientRotation(startAngle),
        endAngle: sweepAngle,
        colors: const [
          Color(0xFF16BAA1),
          Color(0xFFFFAE42),
          Color(0xFFF45656),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle * percent,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) {
    return oldDelegate.percent != percent || oldDelegate.isDark != isDark;
  }
}
