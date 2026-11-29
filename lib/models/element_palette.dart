import 'dart:math';

import 'package:flutter/material.dart';

import 'ecs.dart';

/// One 4-tone ramp per element, shared by tiles, impacts, fusions and HUD so
/// an element always reads the same way wherever it shows up.
class ElementPalette {
  final Color dark;
  final Color mid;
  final Color light;
  final Color core;
  const ElementPalette(this.dark, this.mid, this.light, this.core);

  static const fire = ElementPalette(
    Color(0xFF9A2A12),
    Color(0xFFFF6A2B),
    Color(0xFFFFB347),
    Color(0xFFFFF3B0),
  );
  static const water = ElementPalette(
    Color(0xFF0B4F7A),
    Color(0xFF1FA2E0),
    Color(0xFF7FD8FF),
    Color(0xFFE6FAFF),
  );
  static const wind = ElementPalette(
    Color(0xFF0F6B5E),
    Color(0xFF2DD4BF),
    Color(0xFF99F6E4),
    Color(0xFFF0FDFA),
  );
  static const lightning = ElementPalette(
    Color(0xFF8A6A00),
    Color(0xFFFACC15),
    Color(0xFFFEF08A),
    Color(0xFFFFFDF0),
  );
  static const earth = ElementPalette(
    Color(0xFF4A2F1A),
    Color(0xFF9C6B3C),
    Color(0xFFD6A86A),
    Color(0xFFFFF1D6),
  );
  static const frost = ElementPalette(
    Color(0xFF1C5D85),
    Color(0xFF5CCBF2),
    Color(0xFFB8F0FF),
    Color(0xFFFFFFFF),
  );
  static const poison = ElementPalette(
    Color(0xFF365314),
    Color(0xFF84CC16),
    Color(0xFFD9F99D),
    Color(0xFFF7FEE7),
  );
  static const voidDark = ElementPalette(
    Color(0xFF1E0B3D),
    Color(0xFF8B3FE0),
    Color(0xFFD8B4FE),
    Color(0xFFFCE7FF),
  );
  static const neutral = ElementPalette(
    Color(0xFF5C4A32),
    Color(0xFFFFD9A0),
    Color(0xFFFFEFD2),
    Color(0xFFFFFFFF),
  );

  static ElementPalette of(ElementType type) => switch (type) {
    ElementType.fire => fire,
    ElementType.water => water,
    ElementType.wind => wind,
    ElementType.lightning => lightning,
    ElementType.earth => earth,
    ElementType.frost => frost,
    ElementType.poison => poison,
    ElementType.voidDark => voidDark,
    ElementType.mist => const ElementPalette(
      Color(0xFF3D5A66),
      Color(0xFF9CC7D4),
      Color(0xFFDDF3F8),
      Color(0xFFFFFFFF),
    ),
    ElementType.chainLightning => const ElementPalette(
      Color(0xFF1D5C8C),
      Color(0xFFFACC15),
      Color(0xFFFEF9C3),
      Color(0xFFFFFFFF),
    ),
    ElementType.firestorm => const ElementPalette(
      Color(0xFF8C2A0C),
      Color(0xFFFF7A1A),
      Color(0xFFFFD166),
      Color(0xFFFFF8E1),
    ),
    ElementType.permafrost => const ElementPalette(
      Color(0xFF0E4A73),
      Color(0xFF38BDF8),
      Color(0xFFCFFAFE),
      Color(0xFFFFFFFF),
    ),
    ElementType.superconductor => const ElementPalette(
      Color(0xFF1E3A8A),
      Color(0xFF60A5FA),
      Color(0xFFBAE6FD),
      Color(0xFFF0F9FF),
    ),
    ElementType.avalanche => const ElementPalette(
      Color(0xFF3B5A78),
      Color(0xFF8EC9EB),
      Color(0xFFDDF4FF),
      Color(0xFFFFFFFF),
    ),
    ElementType.explosiveGas => const ElementPalette(
      Color(0xFF4D5B0E),
      Color(0xFFA3E635),
      Color(0xFFFFB703),
      Color(0xFFFFF7D6),
    ),
    ElementType.acidMelt => const ElementPalette(
      Color(0xFF064E3B),
      Color(0xFF22C55E),
      Color(0xFF86EFAC),
      Color(0xFFF0FDF4),
    ),
    ElementType.voidVortex => const ElementPalette(
      Color(0xFF13072B),
      Color(0xFF7C3AED),
      Color(0xFFF0ABFC),
      Color(0xFFFDF4FF),
    ),
    ElementType.lavaBurst => const ElementPalette(
      Color(0xFF7F1D1D),
      Color(0xFFEF4444),
      Color(0xFFFDBA74),
      Color(0xFFFEF9C3),
    ),
    ElementType.none => neutral,
  };
}

/// Small helpers that keep VFX in the same chunky pixel language as the tiles.
class PixelFx {
  /// Additive-ish glow that brightens what is underneath without washing out
  /// pale revealed artwork the way [BlendMode.plus] would.
  static const glow = BlendMode.screen;

  static double snap(double v, double step) => (v / step).roundToDouble() * step;

  static Offset snapOffset(Offset o, double step) =>
      Offset(snap(o.dx, step), snap(o.dy, step));

  /// Deterministic 0..1 noise so particle layouts are stable per cast/frame.
  static double hash(int a, [int b = 0]) {
    final x = sin(a * 127.1 + b * 311.7) * 43758.5453;
    return x - x.floorToDouble();
  }

  /// Draws a crisp square pixel with a 1-tone highlight, snapped to [grid].
  static void pixel(
    Canvas canvas,
    Paint paint,
    Offset center,
    double size,
    Color color, {
    double grid = 2,
    Color? highlight,
  }) {
    final s = max(1.0, snap(size, 1));
    final c = snapOffset(center, grid);
    paint
      ..style = PaintingStyle.fill
      ..color = color;
    final rect = Rect.fromCenter(center: c, width: s, height: s);
    canvas.drawRect(rect, paint);
    if (highlight != null && s >= 3) {
      paint.color = highlight;
      canvas.drawRect(
        Rect.fromLTWH(rect.left, rect.top, s * 0.5, s * 0.5),
        paint,
      );
    }
  }

  /// Soft radial glow composited with [glow].
  static void bloom(
    Canvas canvas,
    Paint paint,
    Offset center,
    double radius,
    Color color,
    double alpha,
  ) {
    if (alpha <= 0.01 || radius <= 0) return;
    paint
      ..style = PaintingStyle.fill
      ..blendMode = glow
      ..color = const Color(0xFFFFFFFF)
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: alpha),
          color.withValues(alpha: alpha * 0.35),
          color.withValues(alpha: 0),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
    paint
      ..shader = null
      ..blendMode = BlendMode.srcOver;
  }
}
