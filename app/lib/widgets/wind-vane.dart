import 'dart:math' as math;
import 'package:bgws/helpers.dart';
import 'package:material_ui/material_ui.dart';

class WindVaneWidget extends StatefulWidget {
  final int angle;
  final double speed;
  final double size;

  const WindVaneWidget({
    super.key,
    required this.angle,
    required this.speed,
    this.size = 240,
  });

  @override
  State<WindVaneWidget> createState() => _CompassWidgetState();
}

class _CompassWidgetState extends State<WindVaneWidget> {
  int _previousAngle = 0;

  @override
  void didUpdateWidget(covariant WindVaneWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.angle != widget.angle) {
      // Calculate the shortest rotation path to prevent a 360-degree spin at North
      int delta = (widget.angle - (_previousAngle % 360) + 540) % 360 - 180;
      _previousAngle += delta;
    }
  }

  @override
  void initState() {
    super.initState();
    _previousAngle = widget.angle;
  }

  @override
  Widget build(BuildContext context) {
    final normalizedAngle = (widget.angle % 360 + 360) % 360;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 1. Rotating Dial (Ticks + Cardinal Letters)
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: _previousAngle.toDouble()),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            builder: (context, animatedAngle, child) {
              return Transform.rotate(
                // Negative rotation keeps North aligned with true heading
                angle: -animatedAngle * (math.pi / 180),
                child: child,
              );
            },
            child: CustomPaint(
              size: Size(widget.size, widget.size),
              painter: _CompassDialPainter(),
            ),
          ),

          // 2. Fixed Top Indicator Triangle
          Positioned(
            top: 4,
            child: Icon(
              Icons.arrow_drop_down,
              size: widget.size * 0.14,
              color: Colors.deepOrange,
            ),
          ),

          // 3. Center Digital Readout
          Container(
            width: widget.size * 0.5,
            height: widget.size * 0.5,
            decoration: BoxDecoration(
              color: const Color.fromARGB(62, 30, 34, 42),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Center(child: Column(children: [
                    Text(
                      widget.speed.toStringAsFixed(2),
                      style: TextStyle(
                        color: Colors.deepOrange,
                        fontFamily: 'Aldrich',
                        fontSize: widget.size * 0.1,
                      ),
                    ),
                    Text(
                      ' km/h',
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: 'Aldrich',
                        fontSize: widget.size * 0.03,
                      ),
                    ),
                  ])
                ),
                Text(
                  windDir(normalizedAngle),
                  style: TextStyle(
                    color: Colors.deepOrange,
                    fontSize: widget.size * 0.09,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${normalizedAngle.round()}°',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: widget.size * 0.065,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompassDialPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Background Circle
    final bgPaint = Paint()
      ..color = const Color.fromARGB(103, 20, 23, 29)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, bgPaint);

    // Outer Border
    final borderPaint = Paint()
      ..color = Colors.white24
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, radius - 1, borderPaint);

    // Draw 72 tick marks (every 5 degrees)
    for (int i = 0; i < 360; i += 5) {
      final isMajor = i % 30 == 0;
      final isCardinal = i % 90 == 0;
      final tickLength = isCardinal ? 14.0 : (isMajor ? 10.0 : 5.0);

      final tickPaint = Paint()
        ..color = i == 0
            ? Colors.redAccent
            : (isMajor ? Colors.white70 : Colors.white24)
        ..strokeWidth = isMajor ? 2.0 : 1.0
        ..strokeCap = StrokeCap.round;

      final angleRad = (i - 90) * (math.pi / 180);
      final outerPoint = Offset(
        center.dx + (radius - 8) * math.cos(angleRad),
        center.dy + (radius - 8) * math.sin(angleRad),
      );
      final innerPoint = Offset(
        center.dx + (radius - 8 - tickLength) * math.cos(angleRad),
        center.dy + (radius - 8 - tickLength) * math.sin(angleRad),
      );

      canvas.drawLine(innerPoint, outerPoint, tickPaint);
    }

    // Draw Cardinal Labels (N, E, S, W)
    const labels = {0: 'N', 90: 'E', 180: 'S', 270: 'W'};
    labels.forEach((deg, label) {
      final angleRad = (deg - 90) * (math.pi / 180);
      final textRadius = radius - 34;
      final offset = Offset(
        center.dx + textRadius * math.cos(angleRad),
        center.dy + textRadius * math.sin(angleRad),
      );

      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: deg == 0 ? Colors.redAccent : Colors.white,
            fontSize: size.width * 0.075,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      canvas.save();
      canvas.translate(offset.dx, offset.dy);
      // Keep letters upright relative to the dial
      canvas.rotate(deg * (math.pi / 180));
      textPainter.paint(
        canvas,
        Offset(-textPainter.width / 2, -textPainter.height / 2),
      );
      canvas.restore();
    });
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
