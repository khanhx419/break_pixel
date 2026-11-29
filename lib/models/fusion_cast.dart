import 'dart:math';

import 'package:flutter/material.dart';

import 'ecs.dart';
import 'element_palette.dart';

class FusionRules {
  static String hint(ElementType type) => switch (type) {
    ElementType.chainLightning =>
      'Cần khối ướt. Sét đánh khối ngắm rồi nhảy qua tối đa 24 ô ướt tiếp giáp; chuẩn bị mạng dẫn trước khi bấm.',
    ElementType.superconductor =>
      'Cần khối đông cứng. Đánh 12 ô quanh điểm ngắm; ô đang đông bị Vỡ Băng mất thêm 8% HP tối đa.',
    ElementType.explosiveGas =>
      'Cần khối nhiễm độc. Nổ bán kính lớn tối đa 28 ô, sát thương giảm theo khoảng cách.',
    ElementType.acidMelt =>
      'Cần khối ướt. Gây 20% HP tối đa sát thương thật cho 12 ô, ăn mòn 25% HP tối đa một lần mỗi ô.',
    ElementType.avalanche =>
      'Ngắm một khối để chọn hàng ngang. Sóng tuyết lan từ điểm ngắm ra hai đầu hàng.',
    ElementType.firestorm =>
      'Bão lửa bám theo bóng trong 4 giây, mỗi nhịp đốt 8 ô gần nhất. Lướt dọc mép cụm khối.',
    ElementType.permafrost =>
      'Đóng băng giòn 14 ô trong 6 giây: khối nhận thêm 50% sát thương. Đánh tiếp ngay sau đó.',
    ElementType.voidVortex =>
      'Trường điện 2,5 giây giật nhiều nhịp và gắn Hắc ấn: khối dưới 8% HP bị kết liễu.',
    ElementType.mist =>
      'Đặt vùng sương gây sát thương trong 4 giây. Ngắm cụm dày để giữ nhiều mục tiêu trong vùng.',
    ElementType.lavaBurst =>
      'Nổ dung nham quanh điểm ngắm, để lại bỏng. Dùng để mở một lối xuyên cụm khối.',
    _ => '',
  };
}

/// One cast uses a fixed set of strokes plus a bounded pixel burst, sized to
/// the exact area the engine damages so what you see is what gets hit.
class FusionCast {
  static const windup = 0.35;
  /// Fusion areas are measured in tiles, so balance does not change with the
  /// screen size or with how dense an endless board gets.
  static const firestormAuraTiles = 2.7;
  static const avalancheTilesPerSecond = 19.0;

  /// Real gameplay radius of each fusion in tiles, shared with the engine.
  static double reachTiles(ElementType type) => switch (type) {
    ElementType.mist => 2.6,
    ElementType.chainLightning => 2.5,
    ElementType.firestorm => 3.0,
    ElementType.permafrost => 2.8,
    ElementType.superconductor => 3.0,
    ElementType.explosiveGas => 3.4,
    ElementType.acidMelt => 2.0,
    ElementType.voidVortex => 3.0,
    ElementType.lavaBurst => 2.3,
    _ => 2.5,
  };

  static double activeFor(ElementType type) => switch (type) {
    ElementType.chainLightning => 0.75,
    ElementType.mist => 0.8,
    ElementType.firestorm => 0.95,
    ElementType.permafrost => 1.05,
    ElementType.superconductor => 0.8,
    ElementType.explosiveGas => 1.05,
    ElementType.acidMelt => 1.0,
    ElementType.voidVortex => 0.7,
    ElementType.lavaBurst => 1.15,
    _ => 0.9,
  };

  final ElementType type;
  Offset center;
  final Color color;
  final String targetId;
  Rect board;
  late final double duration = windup + _activeDuration;
  // Fronts advance in tiles per second, matching the engine's hit delays.
  double get _tilesPerSec => tile;
  double age = 0;
  FusionCast({
    required this.type,
    required this.center,
    required this.color,
    required this.targetId,
    required this.board,
    this.tile = 28,
  });

  /// Board tile size in pixels when the cast was made.
  double tile;
  double get reach => reachTiles(type) * tile;
  double get avalancheSpeed => avalancheTilesPerSecond * tile;
  ElementPalette get palette => ElementPalette.of(type);
  int get _seed => targetId.hashCode;

  double get _activeDuration {
    if (type != ElementType.avalanche) return activeFor(type);
    final far = max(center.dx - board.left, board.right - center.dx);
    return (far / avalancheSpeed + 0.4).clamp(0.6, 2.2);
  }

  void draw(Canvas canvas, Paint paint) {
    paint
      ..shader = null
      ..maskFilter = null
      ..blendMode = BlendMode.srcOver;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (age < windup) {
      _drawWindup(canvas, paint, (age / windup).clamp(0.0, 1.0));
    } else {
      final active = age - windup;
      final t = (active / _activeDuration).clamp(0.0, 1.0);
      _drawActive(canvas, paint, active, t);
    }
    canvas.restore();
    paint
      ..shader = null
      ..maskFilter = null
      ..blendMode = BlendMode.srcOver
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.miter
      ..style = PaintingStyle.fill;
  }

  // ---------------------------------------------------------------- windup

  /// Telegraph: the exact damage area fades in while energy converges.
  void _drawWindup(Canvas canvas, Paint paint, double p) {
    final pal = palette;
    final ease = 1 - pow(1 - p, 2).toDouble();

    // Area telegraph
    if (type == ElementType.avalanche) {
      final left = board.left - center.dx;
      final right = board.right - center.dx;
      final h = 18.0;
      paint
        ..style = PaintingStyle.fill
        ..color = pal.light.withValues(alpha: 0.12 * ease);
      canvas.drawRect(Rect.fromLTRB(left, -h / 2, right, h / 2), paint);
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = pal.core.withValues(alpha: 0.55 * ease);
      for (final y in [-h / 2, h / 2]) {
        for (double x = left; x < right; x += 10) {
          canvas.drawLine(Offset(x, y), Offset(min(x + 5, right), y), paint);
        }
      }
    } else if (type != ElementType.firestorm) {
      paint
        ..style = PaintingStyle.fill
        ..color = pal.mid.withValues(alpha: 0.1 * ease);
      canvas.drawCircle(Offset.zero, reach, paint);
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = pal.light.withValues(alpha: 0.6 * ease);
      _dashed(canvas, paint, reach, 30, age * 0.8);
    }

    // Converging pixel motes
    for (int i = 0; i < 12; i++) {
      final a = i * pi / 6 + PixelFx.hash(i, _seed) * 0.4;
      final d = 8 + (1 - ease) * (reach * 0.7);
      PixelFx.pixel(
        canvas,
        paint,
        Offset(cos(a), sin(a)) * d,
        2.5 + (i % 3),
        (i.isEven ? pal.core : pal.light).withValues(alpha: 0.4 + 0.6 * p),
      );
    }

    // Rune ring (small, spins up)
    final r = 22.0 - p * 6;
    paint
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square
      ..strokeWidth = 2.0
      ..color = pal.mid.withValues(alpha: 0.85);
    for (int i = 0; i < 6; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: r),
        i * pi / 3 + age * 6,
        0.6,
        false,
        paint,
      );
    }
    PixelFx.bloom(canvas, paint, Offset.zero, 14 + p * 10, pal.light, 0.5 * p);
    PixelFx.pixel(canvas, paint, Offset.zero, 3 + p * 5, pal.core);
  }

  // ---------------------------------------------------------------- active

  void _drawActive(Canvas canvas, Paint paint, double active, double t) {
    final alpha = 1 - t;
    // Detonation flash shared by every cast, scaled to its area.
    if (active < 0.12) {
      final f = 1 - active / 0.12;
      PixelFx.bloom(canvas, paint, Offset.zero, reach * 0.7, palette.core, f * 0.9);
    }
    switch (type) {
      case ElementType.avalanche:
        _avalanche(canvas, paint, active, t, alpha);
      case ElementType.superconductor:
        _superconductor(canvas, paint, active, t, alpha);
      case ElementType.permafrost:
        _permafrost(canvas, paint, active, t, alpha);
      case ElementType.voidVortex:
        _voidImplosion(canvas, paint, active, t, alpha);
      case ElementType.firestorm:
        _firestorm(canvas, paint, active, t, alpha);
      case ElementType.mist:
        _mist(canvas, paint, active, t, alpha);
      case ElementType.explosiveGas:
        _explosiveGas(canvas, paint, active, t, alpha);
      case ElementType.acidMelt:
        _acid(canvas, paint, active, t, alpha);
      case ElementType.lavaBurst:
        _lava(canvas, paint, active, t, alpha);
      case ElementType.chainLightning:
        _chainLightning(canvas, paint, active, t, alpha);
      default:
        _ring(canvas, paint, reach * t, palette.light, alpha, 2.5);
    }
  }

  // ---------------------------------------------------------------- helpers

  void _dashed(Canvas canvas, Paint paint, double r, int n, double phase) {
    final sweep = (2 * pi / n) * 0.55;
    final rect = Rect.fromCircle(center: Offset.zero, radius: r);
    for (int i = 0; i < n; i++) {
      canvas.drawArc(rect, phase + i * 2 * pi / n, sweep, false, paint);
    }
  }

  void _ring(
    Canvas canvas,
    Paint paint,
    double r,
    Color c,
    double alpha,
    double width,
  ) {
    if (r <= 0.5) return;
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 3 * alpha + 1
      ..blendMode = PixelFx.glow
      ..color = c.withValues(alpha: alpha * 0.35);
    canvas.drawCircle(Offset.zero, r, paint);
    paint
      ..blendMode = BlendMode.srcOver
      ..strokeWidth = width * alpha + 0.6
      ..color = c.withValues(alpha: alpha * 0.95);
    canvas.drawCircle(Offset.zero, r, paint);
  }

  /// Square particles thrown out from the centre along ballistic paths.
  void _burst(
    Canvas canvas,
    Paint paint, {
    required int count,
    required double active,
    required double speed,
    required double gravity,
    required List<Color> colors,
    required double alpha,
    double size = 3.5,
    double maxDist = double.infinity,
    int salt = 0,
  }) {
    for (int i = 0; i < count; i++) {
      final h1 = PixelFx.hash(i, _seed + salt);
      final h2 = PixelFx.hash(i + 97, _seed + salt);
      final a = i * 2 * pi / count + h1 * 0.6;
      final v = speed * (0.55 + h2 * 0.6);
      var d = Offset(cos(a), sin(a)) * v * active;
      if (d.distance > maxDist) d = d / d.distance * maxDist;
      final p = d + Offset(0, gravity * active * active);
      PixelFx.pixel(
        canvas,
        paint,
        p,
        size * (0.6 + h2 * 0.8) * (0.5 + alpha * 0.5),
        colors[i % colors.length].withValues(alpha: alpha),
        highlight: i % 3 == 0 ? Colors.white.withValues(alpha: alpha * 0.8) : null,
      );
    }
  }

  // ---------------------------------------------------------------- casts

  /// Lở Tuyết: two curling snow waves roll out from the aim point along the
  /// row at the engine's hit speed, throwing spray and ice boulders, and
  /// leave a glittering frost sheet behind.
  void _avalanche(Canvas canvas, Paint paint, double active, double t, double alpha) {
    final pal = palette;
    final frost = ElementPalette.frost;
    final left = board.left - center.dx;
    final right = board.right - center.dx;
    final front = active * avalancheSpeed;
    final l = max(left, -front);
    final r = min(right, front);
    final band = tile * 1.15;
    final fade = 1 - ((t - 0.7) / 0.3).clamp(0.0, 1.0);

    // 1. Frost sheet left behind: icy body that thins out toward the centre
    final sheet = Rect.fromLTRB(l, -band / 2, r, band / 2);
    paint
      ..style = PaintingStyle.fill
      ..color = const Color(0xFFFFFFFF)
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          frost.light.withValues(alpha: 0),
          frost.light.withValues(alpha: 0.35 * fade),
          pal.core.withValues(alpha: 0.6 * fade),
          frost.mid.withValues(alpha: 0.45 * fade),
          frost.dark.withValues(alpha: 0),
        ],
        stops: const [0.0, 0.25, 0.55, 0.82, 1.0],
      ).createShader(sheet);
    canvas.drawRect(sheet, paint);
    paint.shader = null;

    // Packed-snow floor line with a crisp highlight
    paint
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square
      ..strokeWidth = max(1.5, tile * 0.12)
      ..color = pal.core.withValues(alpha: 0.85 * fade);
    canvas.drawLine(Offset(l, band * 0.36), Offset(r, band * 0.36), paint);
    paint
      ..strokeWidth = 1
      ..color = frost.mid.withValues(alpha: 0.7 * fade);
    canvas.drawLine(Offset(l, band * 0.46), Offset(r, band * 0.46), paint);

    // Glitter: deterministic twinkling crystals on the trail
    final span = right - left;
    final count = (span / (tile * 0.55)).clamp(8, 60).toInt();
    for (int i = 0; i < count; i++) {
      final h = PixelFx.hash(i, _seed + 21);
      final x = left + (i + h) / count * span;
      if (x < l || x > r) continue;
      final y = (PixelFx.hash(i, 5) - 0.5) * band * 0.7;
      final tw = 0.5 + 0.5 * sin(active * 14 + i * 1.7);
      PixelFx.pixel(
        canvas,
        paint,
        Offset(x, y),
        max(1.5, tile * (0.08 + tw * 0.08)),
        (i % 3 == 0 ? pal.core : frost.light).withValues(alpha: fade * tw),
      );
    }

    // 2. Rolling waves at both fronts
    for (final dir in [-1.0, 1.0]) {
      final x = dir < 0 ? l : r;
      final edge = dir < 0 ? left : right;
      // Once a wave hits the wall it bursts into a dust cloud and collapses.
      final overshoot = (front - edge.abs()).clamp(0.0, double.infinity);
      final crash = (overshoot / (tile * 4)).clamp(0.0, 1.0);
      final waveA = fade * (1 - crash);
      _avalancheWave(canvas, paint, Offset(x, 0), dir, band, active, waveA);
      if (crash > 0) {
        _avalancheCrash(canvas, paint, Offset(x, 0), dir, band, crash, fade);
      }
    }
  }

  void _avalancheWave(
    Canvas canvas,
    Paint paint,
    Offset at,
    double dir,
    double band,
    double active,
    double a,
  ) {
    if (a <= 0.01) return;
    final pal = palette;
    final frost = ElementPalette.frost;
    final u = tile;
    final bob = sin(active * 22) * u * 0.06;

    // Glow pushing ahead of the wave
    PixelFx.bloom(canvas, paint, at + Offset(dir * u * 0.4, -band * 0.2), u * 2.2, frost.light, 0.55 * a);

    // Curling crest silhouette (back slope → peak → curl lip → foot)
    // Crest rises out of the ground over the first 0.15s.
    final rise = Curves.easeOutBack.transform((active / 0.15).clamp(0.0, 1.0));
    Offset p(double fx, double fy) => at +
        Offset(dir * fx * u, band * 0.5 + (fy - 0.5) * band * rise + bob);
    final crest = Path()
      ..moveTo(p(-3.2, 0.5).dx, p(-3.2, 0.5).dy)
      ..quadraticBezierTo(p(-2.0, 0.2).dx, p(-2.0, 0.2).dy, p(-1.1, -0.55).dx, p(-1.1, -0.55).dy)
      ..quadraticBezierTo(p(-0.5, -1.15).dx, p(-0.5, -1.15).dy, p(0.25, -0.95).dx, p(0.25, -0.95).dy)
      ..quadraticBezierTo(p(0.7, -0.75).dx, p(0.7, -0.75).dy, p(0.55, -0.35).dx, p(0.55, -0.35).dy)
      ..quadraticBezierTo(p(0.1, -0.55).dx, p(0.1, -0.55).dy, p(0.05, -0.1).dx, p(0.05, -0.1).dy)
      ..quadraticBezierTo(p(0.35, 0.2).dx, p(0.35, 0.2).dy, p(0.45, 0.5).dx, p(0.45, 0.5).dy)
      ..close();
    final bounds = crest.getBounds();
    paint
      ..style = PaintingStyle.fill
      ..color = const Color(0xFFFFFFFF)
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          pal.core.withValues(alpha: a),
          frost.light.withValues(alpha: a * 0.95),
          frost.mid.withValues(alpha: a * 0.85),
        ],
      ).createShader(bounds);
    canvas.drawPath(crest, paint);
    paint.shader = null;
    // Shaded underside of the curl and a bright rim on the lip
    paint
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = max(1.2, u * 0.1)
      ..color = frost.dark.withValues(alpha: 0.55 * a);
    canvas.drawPath(crest, paint);
    final lip = Path()
      ..moveTo(p(-1.1, -0.55).dx, p(-1.1, -0.55).dy)
      ..quadraticBezierTo(p(-0.5, -1.15).dx, p(-0.5, -1.15).dy, p(0.25, -0.95).dx, p(0.25, -0.95).dy)
      ..quadraticBezierTo(p(0.7, -0.75).dx, p(0.7, -0.75).dy, p(0.55, -0.35).dx, p(0.55, -0.35).dy);
    paint
      ..strokeWidth = max(1.4, u * 0.13)
      ..color = Colors.white.withValues(alpha: a);
    canvas.drawPath(lip, paint);

    // Speed streaks trailing behind the crest
    paint
      ..strokeCap = StrokeCap.square
      ..strokeWidth = 1.2;
    for (int i = 0; i < 4; i++) {
      final y = (i - 1.5) * band * 0.22;
      final len = u * (2.5 + PixelFx.hash(i, (active * 10).floor()) * 2.5);
      paint.color = Colors.white.withValues(alpha: 0.55 * a);
      canvas.drawLine(at + Offset(-dir * u * 1.4, y), at + Offset(-dir * (u * 1.4 + len), y), paint);
    }

    // Tumbling ice boulders at the foot of the wave
    for (int i = 0; i < 3; i++) {
      final h = PixelFx.hash(i, _seed + 3);
      final s = u * (0.32 + h * 0.22);
      final pos = at + Offset(dir * u * (0.1 - i * 0.75), band * (0.28 - h * 0.15));
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(dir * active * (9 + i * 3));
      final rect = Rect.fromCenter(center: Offset.zero, width: s, height: s);
      paint
        ..style = PaintingStyle.fill
        ..color = frost.mid.withValues(alpha: a);
      canvas.drawRect(rect, paint);
      paint.color = pal.core.withValues(alpha: a);
      canvas.drawRect(Rect.fromLTWH(rect.left, rect.top, s, s * 0.38), paint);
      paint.color = frost.dark.withValues(alpha: a * 0.8);
      canvas.drawRect(Rect.fromLTWH(rect.left, rect.bottom - s * 0.22, s, s * 0.22), paint);
      canvas.restore();
    }

    // Snow spray thrown forward and up off the lip, falling back down
    for (int i = 0; i < 12; i++) {
      final h1 = PixelFx.hash(i, _seed + 17);
      final h2 = PixelFx.hash(i + 31, _seed);
      final life = (active * (2.2 + h1) + h2) % 1.0;
      final origin = p(0.3, -0.9);
      final vx = dir * u * (1.2 + h1 * 2.0);
      final vy = -band * (0.8 + h2 * 0.9);
      final pos = origin + Offset(vx * life, vy * life + band * 2.4 * life * life);
      PixelFx.pixel(
        canvas,
        paint,
        pos,
        max(1.5, u * (0.1 + h2 * 0.12)) * (1 - life * 0.5),
        (i.isEven ? pal.core : frost.light).withValues(alpha: a * (1 - life)),
      );
    }
    paint
      ..strokeJoin = StrokeJoin.miter
      ..strokeCap = StrokeCap.butt;
  }

  /// Wave hits the board wall: a burst of powder and chunks, then settles.
  void _avalancheCrash(
    Canvas canvas,
    Paint paint,
    Offset at,
    double dir,
    double band,
    double k,
    double fade,
  ) {
    final pal = palette;
    final a = (1 - k) * fade;
    if (a <= 0.01) return;
    PixelFx.bloom(canvas, paint, at, tile * (1.5 + k * 2.5), pal.core, 0.6 * a);
    for (int i = 0; i < 14; i++) {
      final h1 = PixelFx.hash(i, _seed + 51);
      final h2 = PixelFx.hash(i + 7, _seed + 51);
      final ang = -pi / 2 - dir * (0.2 + h1 * 1.4);
      final d = tile * (0.5 + k * (2.0 + h2 * 2.5));
      final pos = at + Offset(cos(ang) * d, sin(ang) * d + band * 2.0 * k * k);
      PixelFx.pixel(
        canvas,
        paint,
        pos,
        max(1.5, tile * (0.12 + h2 * 0.18)),
        (i.isEven ? pal.core : ElementPalette.frost.light).withValues(alpha: a),
      );
    }
  }

  void _superconductor(Canvas canvas, Paint paint, double active, double t, double alpha) {
    final pal = palette;
    final grow = (active / 0.1).clamp(0.0, 1.0);
    final rr = reach * grow;
    // Hex field at real reach
    for (int ring = 0; ring < 2; ring++) {
      final r = rr * (ring == 0 ? 1.0 : 0.55);
      final hex = Path();
      for (int i = 0; i < 6; i++) {
        final a = i * pi / 3 + t * (ring == 0 ? 0.5 : -0.8);
        final pt = Offset(cos(a), sin(a)) * r;
        i == 0 ? hex.moveTo(pt.dx, pt.dy) : hex.lineTo(pt.dx, pt.dy);
      }
      hex.close();
      paint
        ..style = PaintingStyle.stroke
        ..blendMode = PixelFx.glow
        ..strokeWidth = ring == 0 ? 5.0 : 3.0
        ..color = pal.mid.withValues(alpha: alpha * 0.45);
      canvas.drawPath(hex, paint);
      paint
        ..blendMode = BlendMode.srcOver
        ..strokeWidth = 1.4
        ..color = pal.core.withValues(alpha: alpha * 0.95);
      canvas.drawPath(hex, paint);
    }
    // Circuit arms (re-jittered every 50ms for a live current)
    final tick = (active * 20).floor();
    for (int i = 0; i < 6; i++) {
      final a = i * pi / 3 + t * 0.4;
      final dir = Offset(cos(a), sin(a));
      final n = Offset(-dir.dy, dir.dx);
      final path = Path()..moveTo(dir.dx * 6, dir.dy * 6);
      for (int k = 1; k <= 5; k++) {
        final j = (PixelFx.hash(i * 13 + k, tick) - 0.5) * 14;
        final p = dir * (rr * k / 5) + n * (k == 5 ? 0 : j);
        path.lineTo(p.dx, p.dy);
      }
      paint
        ..blendMode = PixelFx.glow
        ..strokeWidth = 5
        ..color = ElementPalette.frost.mid.withValues(alpha: alpha * 0.4);
      canvas.drawPath(path, paint);
      paint
        ..blendMode = BlendMode.srcOver
        ..strokeWidth = 1.5
        ..color = pal.core.withValues(alpha: alpha);
      canvas.drawPath(path, paint);
      PixelFx.pixel(canvas, paint, dir * rr, 5 * alpha + 2, pal.core.withValues(alpha: alpha));
    }
    _burst(
      canvas,
      paint,
      count: 14,
      active: active,
      speed: 160,
      gravity: 60,
      colors: [ElementPalette.frost.light, pal.core, ElementPalette.lightning.light],
      alpha: alpha,
      maxDist: reach,
    );
  }

  void _permafrost(Canvas canvas, Paint paint, double active, double t, double alpha) {
    final pal = palette;
    // Frost front advances at the same speed the engine freezes tiles.
    final front = min(reach, active * 18.5 * _tilesPerSec);
    final hold = (1 - ((t - 0.7) / 0.3).clamp(0.0, 1.0));

    // Ice sheet
    paint
      ..style = PaintingStyle.fill
      ..color = const Color(0xFFFFFFFF)
      ..shader = RadialGradient(
        colors: [
          pal.core.withValues(alpha: 0.35 * hold),
          pal.light.withValues(alpha: 0.22 * hold),
          pal.mid.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: front));
    canvas.drawCircle(Offset.zero, front, paint);
    paint.shader = null;

    // Six crystal spines with chevrons, growing with the front
    paint
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;
    for (int i = 0; i < 6; i++) {
      final a = i * pi / 3 + 0.26;
      final dir = Offset(cos(a), sin(a));
      paint
        ..blendMode = PixelFx.glow
        ..strokeWidth = 5
        ..color = pal.mid.withValues(alpha: 0.4 * hold);
      canvas.drawLine(dir * 6, dir * front, paint);
      paint
        ..blendMode = BlendMode.srcOver
        ..strokeWidth = 1.8
        ..color = pal.core.withValues(alpha: 0.95 * hold);
      canvas.drawLine(dir * 6, dir * front, paint);
      for (final frac in [0.45, 0.72]) {
        if (front < reach * frac) continue;
        final node = dir * (reach * frac);
        final len = reach * (frac < 0.5 ? 0.22 : 0.15);
        for (final side in [-1.0, 1.0]) {
          final tip = node + Offset(cos(a + side * 0.7), sin(a + side * 0.7)) * len;
          paint
            ..strokeWidth = 1.4
            ..color = pal.light.withValues(alpha: 0.9 * hold);
          canvas.drawLine(node, tip, paint);
        }
      }
    }
    // Hard frost edge
    _ring(canvas, paint, front, pal.light, hold, 1.6);
    // Ice chips at the edge
    for (int i = 0; i < 16; i++) {
      final a = i * pi / 8 + PixelFx.hash(i, _seed) * 0.3;
      PixelFx.pixel(
        canvas,
        paint,
        Offset(cos(a), sin(a)) * front,
        2.5 + PixelFx.hash(i, 5) * 3,
        (i.isEven ? pal.core : pal.light).withValues(alpha: hold),
      );
    }
  }

  void _voidImplosion(Canvas canvas, Paint paint, double active, double t, double alpha) {
    final pal = palette;
    // Ring collapses from the reach edge into the core, then a dark pop.
    final collapse = 1 - pow(t, 0.6).toDouble();
    _ring(canvas, paint, reach * collapse, pal.light, alpha, 2.2);
    _burst(
      canvas,
      paint,
      count: 18,
      active: 0.5 - min(active, 0.5),
      speed: reach * 2,
      gravity: 0,
      colors: [pal.light, const Color(0xFFF472B6), pal.core],
      alpha: alpha,
      maxDist: reach,
      size: 3,
    );
  }

  void _firestorm(Canvas canvas, Paint paint, double active, double t, double alpha) {
    final pal = palette;
    final grow = 1 - pow(1 - t, 3).toDouble();
    final r = reach * (0.3 + grow * 0.7);
    paint
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (int arm = 0; arm < 4; arm++) {
      final path = Path();
      for (int j = 0; j <= 16; j++) {
        final u = j / 16;
        final a = arm * pi * 0.5 + active * 6.5 + u * 3.6;
        final pt = Offset(cos(a), sin(a)) * r * (0.1 + u * 0.9);
        j == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      paint
        ..blendMode = PixelFx.glow
        ..strokeWidth = 10 * alpha + 2
        ..color = pal.mid.withValues(alpha: alpha * 0.45);
      canvas.drawPath(path, paint);
      paint
        ..blendMode = BlendMode.srcOver
        ..strokeWidth = 3.5 * alpha + 1
        ..color = pal.light.withValues(alpha: alpha * 0.9);
      canvas.drawPath(path, paint);
      paint
        ..strokeWidth = 1.2
        ..color = pal.core.withValues(alpha: alpha);
      canvas.drawPath(path, paint);
    }
    _ring(canvas, paint, reach * grow, pal.mid, alpha, 2);
    _burst(
      canvas,
      paint,
      count: 16,
      active: active,
      speed: 120,
      gravity: -70,
      colors: [pal.core, pal.light, pal.mid],
      alpha: alpha,
      maxDist: reach,
    );
  }

  void _mist(Canvas canvas, Paint paint, double active, double t, double alpha) {
    final pal = palette;
    final grow = 1 - pow(1 - t, 3).toDouble();
    for (int i = 0; i < 6; i++) {
      final a = i * pi / 3 + t;
      final p = Offset(cos(a), sin(a)) * reach * 0.5 * grow;
      PixelFx.bloom(canvas, paint, p, reach * 0.55, pal.light, 0.4 * alpha);
    }
    _ring(canvas, paint, reach * grow, pal.light, alpha, 1.5);
    _burst(
      canvas,
      paint,
      count: 14,
      active: active,
      speed: reach * 1.3,
      gravity: -40,
      colors: [pal.core, pal.light],
      alpha: alpha,
      maxDist: reach,
      size: 5,
    );
  }

  void _explosiveGas(Canvas canvas, Paint paint, double active, double t, double alpha) {
    final pal = palette;
    const swell = 0.14;
    if (active < swell) {
      // Toxic cloud puffs up before igniting
      final s = active / swell;
      for (int i = 0; i < 6; i++) {
        final a = i * pi / 3;
        PixelFx.bloom(
          canvas,
          paint,
          Offset(cos(a), sin(a)) * reach * 0.35 * s,
          reach * 0.4,
          pal.mid,
          0.55,
        );
      }
      return;
    }
    final k = ((active - swell) / (_activeDuration - swell)).clamp(0.0, 1.0);
    final front = min(reach, (active - swell) * 32 * _tilesPerSec + 10);
    final a2 = 1 - k;
    // Fireball: white core → amber → lime rim
    paint
      ..style = PaintingStyle.fill
      ..blendMode = PixelFx.glow
      ..color = const Color(0xFFFFFFFF)
      ..shader = RadialGradient(
        colors: [
          pal.core.withValues(alpha: a2 * 0.95),
          pal.light.withValues(alpha: a2 * 0.75),
          pal.mid.withValues(alpha: a2 * 0.4),
          pal.mid.withValues(alpha: 0),
        ],
        stops: const [0.0, 0.35, 0.75, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: front));
    canvas.drawCircle(Offset.zero, front, paint);
    paint
      ..shader = null
      ..blendMode = BlendMode.srcOver;
    _ring(canvas, paint, front, pal.light, a2, 2.5);
    // Smoke squares lingering after the blast
    _burst(
      canvas,
      paint,
      count: 20,
      active: active - swell,
      speed: reach * 1.6,
      gravity: -30,
      colors: [pal.dark, const Color(0xFF3F3F2E), pal.light],
      alpha: a2,
      maxDist: reach,
      size: 6,
    );
  }

  void _acid(Canvas canvas, Paint paint, double active, double t, double alpha) {
    final pal = palette;
    final grow = 1 - pow(1 - t, 2).toDouble();
    // Bubbling pool
    paint
      ..style = PaintingStyle.fill
      ..color = const Color(0xFFFFFFFF)
      ..shader = RadialGradient(
        colors: [
          pal.light.withValues(alpha: alpha * 0.6),
          pal.mid.withValues(alpha: alpha * 0.45),
          pal.dark.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: reach));
    canvas.drawCircle(Offset.zero, reach * (0.5 + grow * 0.5), paint);
    paint.shader = null;
    _ring(canvas, paint, reach * (0.5 + grow * 0.5), pal.mid, alpha, 2.0);
    // Bubbles popping across the pool
    for (int i = 0; i < 10; i++) {
      final h = PixelFx.hash(i, _seed + 11);
      final a = h * pi * 2;
      final d = reach * 0.8 * PixelFx.hash(i, 3);
      final life = ((active * 2.5 + h) % 1.0);
      PixelFx.pixel(
        canvas,
        paint,
        Offset(cos(a), sin(a)) * d,
        2 + life * 4,
        pal.core.withValues(alpha: alpha * (1 - life)),
      );
    }
    // Sizzling ripples
    for (int i = 0; i < 3; i++) {
      final r = ((t + i / 3) % 1.0) * reach;
      _ring(canvas, paint, r, pal.light, alpha * (1 - r / reach), 1.0);
    }
    // Droplets arcing out and splashing down
    _burst(
      canvas,
      paint,
      count: 16,
      active: active,
      speed: reach * 1.8,
      gravity: 180,
      colors: [pal.light, pal.mid, pal.core],
      alpha: alpha,
      maxDist: reach,
      size: 4,
    );
  }

  void _lava(Canvas canvas, Paint paint, double active, double t, double alpha) {
    final pal = palette;
    final front = min(reach, active * 23 * _tilesPerSec);
    // Glowing crater
    paint
      ..style = PaintingStyle.fill
      ..blendMode = PixelFx.glow
      ..color = const Color(0xFFFFFFFF)
      ..shader = RadialGradient(
        colors: [
          pal.core.withValues(alpha: alpha * 0.9),
          pal.light.withValues(alpha: alpha * 0.6),
          pal.mid.withValues(alpha: alpha * 0.25),
          pal.mid.withValues(alpha: 0),
        ],
        stops: const [0.0, 0.3, 0.7, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: front));
    canvas.drawCircle(Offset.zero, front, paint);
    paint
      ..shader = null
      ..blendMode = BlendMode.srcOver;
    // Ground fissures radiating to the edge
    paint
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;
    for (int i = 0; i < 8; i++) {
      final a = i * pi / 4 + PixelFx.hash(i, _seed) * 0.4;
      final mid = Offset(cos(a + 0.2), sin(a + 0.2)) * front * 0.5;
      final end = Offset(cos(a), sin(a)) * front;
      paint
        ..strokeWidth = 3.5 * alpha + 0.8
        ..color = pal.dark.withValues(alpha: alpha);
      canvas.drawLine(Offset.zero, mid, paint);
      canvas.drawLine(mid, end, paint);
      paint
        ..strokeWidth = 1.3
        ..color = pal.light.withValues(alpha: alpha);
      canvas.drawLine(Offset.zero, mid, paint);
      canvas.drawLine(mid, end, paint);
    }
    _ring(canvas, paint, front, pal.mid, alpha, 2.2);
    // Molten blobs lobbed out and falling back
    _burst(
      canvas,
      paint,
      count: 18,
      active: active,
      speed: reach * 1.9,
      gravity: 150,
      colors: [pal.core, pal.light, pal.mid],
      alpha: alpha,
      maxDist: reach * 1.05,
      size: 5,
    );
  }

  void _chainLightning(Canvas canvas, Paint paint, double active, double t, double alpha) {
    final pal = palette;
    // Engine draws the hop-by-hop arcs; here the strike point crackles.
    final tick = (active * 24).floor();
    PixelFx.bloom(canvas, paint, Offset.zero, reach * 0.8, pal.mid, alpha * 0.55);
    paint
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.miter;
    for (int i = 0; i < 6; i++) {
      final a = i * pi / 3 + PixelFx.hash(i, tick) * 0.5;
      final dir = Offset(cos(a), sin(a));
      final n = Offset(-dir.dy, dir.dx);
      final len = reach * (0.7 + PixelFx.hash(i + 9, tick) * 0.3) * (0.5 + alpha * 0.5);
      final path = Path()..moveTo(0, 0);
      for (int k = 1; k <= 4; k++) {
        final j = (PixelFx.hash(i * 7 + k, tick) - 0.5) * 12;
        final p = dir * (len * k / 4) + n * (k == 4 ? 0 : j);
        path.lineTo(p.dx, p.dy);
      }
      paint
        ..blendMode = PixelFx.glow
        ..strokeWidth = 6
        ..color = pal.mid.withValues(alpha: alpha * 0.6);
      canvas.drawPath(path, paint);
      paint
        ..blendMode = BlendMode.srcOver
        ..strokeWidth = 2.2
        ..color = pal.light.withValues(alpha: alpha);
      canvas.drawPath(path, paint);
      paint
        ..strokeWidth = 1.0
        ..color = pal.core.withValues(alpha: alpha);
      canvas.drawPath(path, paint);
    }
    _ring(canvas, paint, reach * (0.4 + t * 0.6), pal.light, alpha, 1.8);
    _burst(
      canvas,
      paint,
      count: 12,
      active: active,
      speed: 140,
      gravity: 90,
      colors: [pal.core, pal.light],
      alpha: alpha,
      size: 3,
    );
  }
}
