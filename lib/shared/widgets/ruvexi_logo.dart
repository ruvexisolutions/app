import 'package:flutter/material.dart';

class RuvexiLogoWidget extends StatelessWidget {
  final double fontSize;
  final bool showSubtitle;

  const RuvexiLogoWidget({
    super.key,
    this.fontSize = 22,
    this.showSubtitle = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              'RUVEX',
              style: TextStyle(
                color: const Color(0xFF36251D),
                fontSize: fontSize,
                fontWeight: FontWeight.w800,
                letterSpacing: 3.5,
              ),
            ),
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: -(fontSize * 0.34),
                  left: -(fontSize * 0.04),
                  child: CustomPaint(
                    size: Size(fontSize * 0.42, fontSize * 0.34),
                    painter: _BronzeAccentPainter(),
                  ),
                ),
                Text(
                  'I',
                  style: TextStyle(
                    color: const Color(0xFF36251D),
                    fontSize: fontSize,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ],
        ),
        if (showSubtitle) ...[
          const SizedBox(height: 2),
          Text(
            'SOLUTIONS',
            style: TextStyle(
              color: const Color(0xFF36251D).withValues(alpha: 0.7),
              fontSize: fontSize * 0.38,
              fontWeight: FontWeight.w500,
              letterSpacing: 4.5,
            ),
          ),
        ],
      ],
    );
  }
}

class _BronzeAccentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFB58450)
      ..style = PaintingStyle.fill;

    // Signature slanted bronze parallelogram directly above the I
    final path = Path()
      ..moveTo(size.width * 0.56, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width * 0.44, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

