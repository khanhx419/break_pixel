import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

/// Thuộc tính biến đổi không gian (Vị trí, Vận tốc, Kích thước, Góc quay)
class TransformComponent {
  double x;
  double y;
  double vx;
  double vy;
  double width;
  double height;
  double rotation; // radians

  TransformComponent({
    this.x = 0,
    this.y = 0,
    this.vx = 0,
    this.vy = 0,
    this.width = 28,
    this.height = 28,
    this.rotation = 0,
  });

  Offset get position => Offset(x, y);
  set position(Offset pos) {
    x = pos.dx;
    y = pos.dy;
  }

  Rect get rect =>
      Rect.fromCenter(center: Offset(x, y), width: width, height: height);
}

/// Thuộc tính Máu và Độ bền
class HealthComponent {
  double maxHp;
  double currentHp;
  bool isDestroyed;

  HealthComponent({
    required this.maxHp,
    double? currentHp,
    this.isDestroyed = false,
  }) : currentHp = currentHp ?? maxHp;

  bool takeDamage(double dmg) {
    if (isDestroyed) return false;
    currentHp -= dmg;
    if (currentHp <= 0) {
      currentHp = 0;
      isDestroyed = true;
      return true; // vừa mới bị tiêu diệt
    }
    return false;
  }

  double get hpPercent => maxHp > 0 ? (currentHp / maxHp).clamp(0.0, 1.0) : 0.0;
}

/// Các trạng thái nguyên tố tác động lên thực thể
enum ElementType {
  none,
  fire, // Hỏa
  water, // Thủy
  wind, // Phong
  lightning, // Lôi
  earth, // Địa
  frost, // Băng
  poison, // Độc
  voidDark, // Bóng Tối
  // Các hệ Dung Hợp (Fusion)
  mist, // Sương Mù (Hỏa + Thủy)
  chainLightning, // Nhiễm Điện (Thủy + Lôi)
  firestorm, // Bão Lửa (Hỏa + Phong)
  permafrost, // Băng Vĩnh Cửu (Thủy + Băng)
  superconductor, // Siêu Dẫn (Băng + Lôi)
  avalanche, // Lở Tuyết (Băng + Địa)
  explosiveGas, // Khí Nổ (Độc + Hỏa)
  acidMelt, // Axit Ăn Mòn (Độc + Thủy)
  voidVortex, // Hố Đen Lôi Đình (Bóng Tối + Lôi)
  lavaBurst, // Dung Nham (Hỏa + Địa)
}

/// Thuộc tính tương tác nguyên tố
///
/// Statuses never cancel each other here: one hit carrying Fire + Water (or
/// Fire + Frost) keeps both. Opposing statuses are resolved by the engine as
/// elemental reactions, which reward the combo instead of wasting it.
class ElementAffinityComponent {
  static const frozenBonus = 0.25;
  static const brittleBonus = 0.25;
  static const shockBonus = 0.25;

  double burnTimer = 0; // Thời gian bị cháy
  double burnDps = 0;
  bool isSoaked = false; // Đang bị ướt
  double soakedTimer = 0;
  bool isFrozen = false; // Đông cứng: +25% sát thương nhận vào
  double frozenTimer = 0;
  double brittleTimer = 0; // Giòn (Băng Vĩnh Cửu): thêm +25%
  double poisonTimer = 0; // Bị nhiễm độc
  double poisonDps = 0;
  double voidTimer = 0;
  double shockTimer = 0; // Bị giật điện / nhiễm sét
  double reactionCooldown = 0; // Hồi phản ứng riêng của từng khối

  bool get isBrittle => brittleTimer > 0;

  double get damageMultiplier =>
      1 +
      (isFrozen ? frozenBonus : 0) +
      (isFrozen && isBrittle ? brittleBonus : 0) +
      (shockTimer > 0 ? shockBonus : 0);

  void applyVoid(double duration) {
    voidTimer = math.max(voidTimer, duration);
  }

  void applyFire(double duration, double dps) {
    burnDps = burnTimer > 0 ? math.max(burnDps, dps) : dps;
    burnTimer = math.max(burnTimer, duration);
  }

  void applyWater(double duration) {
    isSoaked = true;
    soakedTimer = math.max(soakedTimer, duration);
  }

  void applyFrost(double duration, {bool brittle = false}) {
    isFrozen = true;
    frozenTimer = math.max(frozenTimer, duration);
    if (brittle) brittleTimer = math.max(brittleTimer, duration);
  }

  void applyPoison(double duration, double dps) {
    poisonDps = poisonTimer > 0 ? math.max(poisonDps, dps) : dps;
    poisonTimer = math.max(poisonTimer, duration);
  }

  void applyShock(double duration) {
    shockTimer = math.max(shockTimer, duration);
  }

  void clearFrozen() {
    isFrozen = false;
    frozenTimer = 0;
    brittleTimer = 0;
  }

  void clearBurn() {
    burnTimer = 0;
  }

  void update(double dt) {
    if (voidTimer > 0) voidTimer = math.max(0, voidTimer - dt);
    if (burnTimer > 0) burnTimer -= dt;
    if (soakedTimer > 0) {
      soakedTimer -= dt;
      if (soakedTimer <= 0) isSoaked = false;
    }
    if (frozenTimer > 0) {
      frozenTimer -= dt;
      if (frozenTimer <= 0) clearFrozen();
    }
    if (brittleTimer > 0) brittleTimer -= dt;
    if (poisonTimer > 0) poisonTimer -= dt;
    if (shockTimer > 0) shockTimer -= dt;
    if (reactionCooldown > 0) reactionCooldown -= dt;
  }
}

/// Thuộc tính hiển thị (Render)
class RenderComponent {
  Color primaryColor;
  Color? borderColor;
  double opacity;
  bool isGlowing;

  RenderComponent({
    required this.primaryColor,
    this.borderColor,
    this.opacity = 1.0,
    this.isGlowing = false,
  });
}

/// Lớp gốc GameEntity kết nối toàn bộ thuộc tính chung theo ECS Pattern
abstract class GameEntity {
  final String id;
  final TransformComponent transform;
  HealthComponent? health;
  ElementAffinityComponent? elementAffinity;
  RenderComponent? render;

  GameEntity({
    required this.id,
    required this.transform,
    this.health,
    this.elementAffinity,
    this.render,
  });

  void update(double dt);
  void draw(Canvas canvas, Paint paint);
}
