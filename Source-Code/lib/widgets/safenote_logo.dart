import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Displays the SafeNote logo image inside a clean rounded squircle container.
/// Falls back to a crisp vector shield-and-note mark if the asset cannot load.
class SafeNoteLogo extends StatelessWidget {
  const SafeNoteLogo({
    super.key,
    this.size = 48,
    this.borderRadius,
    this.showShadow = true,
  });

  static const String assetPath = 'assets/branding/safenote_logo.png';

  final double size;
  final double? borderRadius;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? size * 0.24;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: AppTheme.brandGradient,
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: AppTheme.primaryBlue.withValues(alpha: 0.28),
                  blurRadius: size * 0.28,
                  offset: Offset(0, size * 0.1),
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        assetPath,
        width: size,
        height: size,
        fit: BoxFit.cover,
        semanticLabel: 'SafeNote logo',
        errorBuilder: (_, _, _) => _SafeNoteVectorMark(size: size),
      ),
    );
  }
}

class _SafeNoteVectorMark extends StatelessWidget {
  const _SafeNoteVectorMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _ShieldNotePainter(),
    );
  }
}

class _ShieldNotePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final shieldPath = Path()
      ..moveTo(w * 0.50, h * 0.16)
      ..lineTo(w * 0.80, h * 0.27)
      ..lineTo(w * 0.80, h * 0.53)
      ..quadraticBezierTo(w * 0.80, h * 0.76, w * 0.50, h * 0.86)
      ..quadraticBezierTo(w * 0.20, h * 0.76, w * 0.20, h * 0.53)
      ..lineTo(w * 0.20, h * 0.27)
      ..close();

    final shieldPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawPath(shieldPath, shieldPaint);

    // Note page lines inside the shield
    final linePaint = Paint()
      ..color = AppTheme.primaryBlue
      ..strokeWidth = w * 0.052
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(w * 0.36, h * 0.43),
      Offset(w * 0.64, h * 0.43),
      linePaint,
    );
    canvas.drawLine(
      Offset(w * 0.36, h * 0.56),
      Offset(w * 0.56, h * 0.56),
      linePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Reusable horizontal brand header showing the SafeNote logo and wordmark.
class SafeNoteBrandHeader extends StatelessWidget {
  const SafeNoteBrandHeader({
    super.key,
    this.logoSize = 44,
    this.subtitle = 'Private, clean & organized notes',
  });

  final double logoSize;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        SafeNoteLogo(size: logoSize),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Safe',
                      style: TextStyle(color: colors.onSurface),
                    ),
                    TextSpan(
                      text: 'Note',
                      style: TextStyle(color: colors.primary),
                    ),
                  ],
                ),
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
