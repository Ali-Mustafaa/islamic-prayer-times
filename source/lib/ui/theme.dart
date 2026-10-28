import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF8A2387);
  static const deep = Color(0xFF5B1259);
  static const pink = Color(0xFFC2457F);
  static const lightBg = Color(0xFFF8F2F7);
  static const darkBg = Color(0xFF150B16);
  static const darkCard = Color(0xFF241425);
  static const grief = Color(0xFF555A66);
  static const joy = Color(0xFF2E9E6A);
  static const worship = Color(0xFFC08A2A);

  // Tinted glass: translucent so the background glows through.
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xCC9E2A8E), Color(0xB86A1766), Color(0xC44A0F48)],
  );
  static const cardGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xC28A2387), Color(0xB3C2457F)],
  );
}

/// Glass fill and edge colours for plain (untinted) surfaces.
Color glassFill(bool dark) => dark ? Colors.white.withValues(alpha: 0.07) : Colors.white.withValues(alpha: 0.55);
Color glassEdge(bool dark) => dark ? Colors.white.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.85);

/// Soft glowing blobs behind every screen; the glass surfaces blur and tint them.
class GlassBackground extends StatelessWidget {
  final bool dark;
  final Widget child;
  const GlassBackground({super.key, required this.dark, required this.child});

  @override
  Widget build(BuildContext context) {
    Widget blob(Alignment at, double size, Color c) => Align(
          alignment: at,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [c, c.withValues(alpha: 0)]),
            ),
          ),
        );
    final a = dark ? 0.55 : 0.45;
    return Stack(children: [
      Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: dark
                  ? const [Color(0xFF1C0B1F), Color(0xFF0E0712), Color(0xFF170A1A)]
                  : const [Color(0xFFF6E9F4), Color(0xFFFBF5FA), Color(0xFFF1E4F3)],
            ),
          ),
        ),
      ),
      Positioned.fill(
        child: IgnorePointer(
          child: Stack(children: [
            blob(const Alignment(-1.3, -1.05), 380, const Color(0xFFB0379F).withValues(alpha: a)),
            blob(const Alignment(1.4, -0.35), 320, const Color(0xFFE0609A).withValues(alpha: a * 0.8)),
            blob(const Alignment(-1.2, 0.55), 300, const Color(0xFF7B3FC4).withValues(alpha: a * 0.7)),
            blob(const Alignment(1.3, 1.15), 360, const Color(0xFFD9A441).withValues(alpha: a * 0.45)),
          ]),
        ),
      ),
      child,
    ]);
  }
}

/// A frosted glass panel: blurs what's behind it, with a bright rim like
/// light catching the edge. Pass [gradient] for tinted (purple) glass.
class Glass extends StatelessWidget {
  final Widget child;
  final double radius;
  final Gradient? gradient;
  final EdgeInsetsGeometry? padding;
  final double blur;
  final double? height, width;
  const Glass({
    super.key,
    required this.child,
    this.radius = 22,
    this.gradient,
    this.padding,
    this.blur = 18,
    this.height,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final r = BorderRadius.circular(radius);
    final tinted = gradient != null;
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: [
          BoxShadow(
            color: (tinted ? AppColors.primary : Colors.black).withValues(alpha: tinted ? 0.28 : (dark ? 0.3 : 0.06)),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: r,
              color: tinted ? null : glassFill(dark),
              gradient: gradient,
              border: Border.all(color: tinted ? Colors.white.withValues(alpha: 0.28) : glassEdge(dark), width: 1.2),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: r,
              // the sheen across the top of the glass
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.center,
                colors: [Colors.white.withValues(alpha: tinted ? 0.16 : (dark ? 0.06 : 0.3)), Colors.white.withValues(alpha: 0)],
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

ThemeData buildTheme(bool dark) {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: dark ? const Color(0xFFE59BD9) : AppColors.primary,
    surface: dark ? AppColors.darkCard : Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Cairo',
    // the GlassBackground behind the navigator shows through every screen
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: dark ? AppColors.darkBg : AppColors.lightBg,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        fontFamily: 'Cairo',
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: dark ? Colors.white : const Color(0xFF231024),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: glassFill(dark),
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: glassEdge(dark), width: 1.2),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: dark ? AppColors.darkCard : AppColors.lightBg),
  );
}

/// Domes, minarets and a crescent, drawn as the silhouette in the design.
class MosquePainter extends CustomPainter {
  final Color color;
  final bool crescent;
  MosquePainter({required this.color, this.crescent = true});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Paint()..color = color;
    final base = h;

    void minaret(double x, double width, double height) {
      final top = base - height;
      canvas.drawRect(Rect.fromLTWH(x - width / 2, top, width, height), p);
      canvas.drawRect(Rect.fromLTWH(x - width * 0.8, top + height * 0.25, width * 1.6, width * 0.35), p);
      final cap = Path()
        ..moveTo(x - width / 2, top)
        ..quadraticBezierTo(x - width / 2, top - width * 1.2, x, top - width * 2.2)
        ..quadraticBezierTo(x + width / 2, top - width * 1.2, x + width / 2, top)
        ..close();
      canvas.drawPath(cap, p);
    }

    void dome(double cx, double r, double wallH) {
      final top = base - wallH;
      canvas.drawRect(Rect.fromLTWH(cx - r, top, r * 2, wallH), p);
      final d = Path()
        ..moveTo(cx - r, top)
        ..cubicTo(cx - r, top - r * 1.3, cx - r * 0.1, top - r * 1.25, cx, top - r * 1.7)
        ..cubicTo(cx + r * 0.1, top - r * 1.25, cx + r, top - r * 1.3, cx + r, top)
        ..close();
      canvas.drawPath(d, p);
    }

    minaret(w * 0.12, w * 0.035, h * 0.75);
    minaret(w * 0.88, w * 0.035, h * 0.75);
    minaret(w * 0.3, w * 0.025, h * 0.5);
    minaret(w * 0.7, w * 0.025, h * 0.5);
    dome(w * 0.5, w * 0.13, h * 0.32);
    dome(w * 0.32, w * 0.07, h * 0.2);
    dome(w * 0.68, w * 0.07, h * 0.2);
    canvas.drawRect(Rect.fromLTWH(0, base - h * 0.12, w, h * 0.12), p);

    if (crescent) {
      final c = Offset(w * 0.8, h * 0.12);
      final r = h * 0.09;
      final path = Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: c, radius: r)),
        Path()..addOval(Rect.fromCircle(center: c + Offset(r * 0.45, -r * 0.2), radius: r * 0.85)),
      );
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: math.min(1, color.a * 1.6)));
    }
  }

  @override
  bool shouldRepaint(MosquePainter old) => old.color != color;
}

/// The magenta tool card from the design's Tools screen.
class ToolCard extends StatelessWidget {
  final String title, subtitle, button;
  final IconData icon;
  final VoidCallback onTap;
  const ToolCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.button,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Glass(
        height: 120,
        radius: 20,
        gradient: AppColors.cardGradient,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
                  Text(subtitle, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(button, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(width: 4),
                      const Icon(Icons.play_arrow_rounded, size: 16, color: AppColors.primary),
                    ]),
                  ),
                ],
              ),
            ),
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [Colors.white.withValues(alpha: 0.35), Colors.white.withValues(alpha: 0.05)]),
              ),
              child: Icon(icon, size: 42, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
        child: Row(children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
          ?trailing,
        ]),
      );
}
