import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:break_pixel/core/audio_service.dart';
import 'package:break_pixel/game/game_engine.dart';
import 'package:break_pixel/models/character.dart';
import 'package:break_pixel/models/ecs.dart';
import 'package:break_pixel/models/element.dart';
import 'package:break_pixel/models/game_entities.dart';
import 'package:break_pixel/models/pixel_art_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => AudioService.soundEnabled = false);
  tearDown(() => AudioService.soundEnabled = true);

  GameEngine create({double hp = 1e6}) {
    final engine = GameEngine(
      role: RoleInfo.allRoles.first,
      race: RaceInfo.allRaces.first,
      level: MemeLevel.allLevels.first,
      randomSeed: 7,
    )..resize(const Size(400, 600));
    engine.player.transform.vx = engine.player.transform.vy = 0;
    for (final block in engine.blocks) {
      if (!block.health!.isDestroyed) {
        block.health!.maxHp = block.health!.currentHp = hp;
      }
    }
    return engine;
  }

  /// Unlock and cast [type], then let the windup and every delayed hit land.
  PixelBlock castAndSettle(
    GameEngine engine,
    ElementType type, {
    void Function(GameEngine)? prepare,
  }) {
    final recipe = ElementData.fusionElements.firstWhere((d) => d.type == type);
    for (final element in recipe.ingredients!) {
      engine.addElement(element);
    }
    expect(engine.fuseElements(recipe.ingredients![0], recipe.ingredients![1]), isTrue);
    engine.totalDestroyedBlocks = GameEngine.fusionUnlockBlocks;
    prepare?.call(engine);
    expect(engine.castFusion(), isTrue);
    final target = engine.blocks.firstWhere(
      (b) => b.id == engine.pendingFusion!.targetId,
    );
    for (int i = 0; i < 30; i++) {
      engine.update(0.05);
    }
    return target;
  }

  test('Statuses from one hit never cancel each other', () {
    final a = ElementAffinityComponent()
      ..applyFire(3, 10)
      ..applyWater(5)
      ..applyFrost(4);
    expect(a.burnTimer, greaterThan(0));
    expect(a.isSoaked, isTrue);
    expect(a.isFrozen, isTrue);
    a.applyFire(3, 10);
    expect(a.isFrozen, isTrue, reason: 'Fire must not silently thaw; Melt does');
  });

  test('Frost alone is +25%; Permafrost brittle adds another +25%', () {
    final a = ElementAffinityComponent()..applyFrost(4);
    expect(a.damageMultiplier, 1.25);
    a.applyFrost(4, brittle: true);
    expect(a.damageMultiplier, 1.5);
    a.update(5);
    expect(a.damageMultiplier, 1.0);
    expect(a.isBrittle, isFalse);
  });

  test('Void mark executes tiles that fall under 8% HP', () {
    final block = PixelBlock(
      id: 'v',
      col: 0,
      row: 0,
      transform: TransformComponent(),
      health: HealthComponent(maxHp: 100, currentHp: 12),
      elementAffinity: ElementAffinityComponent()..applyVoid(3),
      render: RenderComponent(primaryColor: Colors.grey),
      memeColor: Colors.red,
    );
    // 4 * 1.3 (weak bonus) = 5.2 → 6.8 HP left (< 8%) → executed.
    expect(block.takeDamage(4), isTrue);
    expect(block.health!.isDestroyed, isTrue);
  });

  test('Fire + Water and Fire + Frost loadouts trigger reactions in combat', () {
    for (final pair in [
      [ElementType.fire, ElementType.water],
      [ElementType.fire, ElementType.frost],
      [ElementType.lightning, ElementType.poison],
      [ElementType.lightning, ElementType.water],
    ]) {
      final engine = create();
      for (final e in pair) {
        engine.addElement(e);
      }
      engine.player.transform.vx = 120;
      engine.player.transform.vy = 90;
      for (int i = 0; i < 60 * 12; i++) {
        engine.update(1 / 60);
      }
      final total = engine.reactionStats.values.fold<int>(0, (s, v) => s + v);
      expect(total, greaterThan(0), reason: '$pair produced no reaction');
      engine.dispose();
    }
  });

  for (final type in [
    ElementType.chainLightning,
    ElementType.superconductor,
    ElementType.voidVortex,
    ElementType.permafrost,
    ElementType.acidMelt,
    ElementType.lavaBurst,
    ElementType.explosiveGas,
    ElementType.avalanche,
  ]) {
    test('${type.name} damages the tile it was aimed at', () {
      final engine = create();
      final target = castAndSettle(
        engine,
        type,
        prepare: (e) {
          for (final b in e.blocks) {
            b.elementAffinity!
              ..applyWater(10)
              ..applyPoison(10, 0);
            if (type == ElementType.superconductor) b.elementAffinity!.applyFrost(10);
          }
        },
      );
      expect(target.health!.currentHp, lessThan(target.health!.maxHp));
      engine.dispose();
    });
  }

  test('Superconductor shatters frozen tiles for 8% max HP', () {
    double lossWith(bool frozen) {
      final engine = create();
      final target = castAndSettle(
        engine,
        ElementType.superconductor,
        prepare: (e) {
          for (final b in e.blocks) {
            b.elementAffinity!.applyFrost(frozen ? 10 : 0.01);
          }
          if (!frozen) {
            // Valid target needs frost; thaw everything except the aim tile.
            final aim = e.fusionTarget()!;
            for (final b in e.blocks) {
              if (b != aim) b.elementAffinity!.clearFrozen();
            }
          }
        },
      );
      final loss = target.health!.maxHp - target.health!.currentHp;
      engine.dispose();
      return loss;
    }

    expect(lossWith(true), greaterThan(1e6 * 0.08));
  });

  test('Acid still hurts tiles that were already damaged', () {
    final engine = create();
    late double before;
    late PixelBlock aim;
    castAndSettle(
      engine,
      ElementType.acidMelt,
      prepare: (e) {
        for (final b in e.blocks) {
          b.elementAffinity!.applyWater(10);
        }
        aim = e.fusionTarget()!;
        aim.health!.currentHp = aim.health!.maxHp * 0.5;
        before = aim.health!.currentHp;
      },
    );
    expect(before - aim.health!.currentHp, greaterThanOrEqualTo(1e6 * 0.2));
    engine.dispose();
  });

  test('Permafrost now deals damage and leaves tiles brittle', () {
    final engine = create();
    final target = castAndSettle(engine, ElementType.permafrost);
    expect(target.health!.currentHp, lessThan(1e6));
    expect(
      engine.blocks.where((b) => b.elementAffinity!.isBrittle).length,
      inInclusiveRange(2, 14),
    );
    engine.dispose();
  });

  test('Fusion burst budgets stay within a 2.5x band of each other', () {
    // Unkillable tiles, measured against an identical run without the cast
    // so weapon swings and setup DoT do not count. Acid and Superconductor
    // scale with max HP and are covered by their own tests above.
    double run(ElementData recipe, {required bool cast}) {
      final engine = create();
      for (final element in recipe.ingredients!) {
        engine.addElement(element);
      }
      engine.fuseElements(recipe.ingredients![0], recipe.ingredients![1]);
      engine.totalDestroyedBlocks = GameEngine.fusionUnlockBlocks;
      for (final b in engine.blocks) {
        b.elementAffinity!
          ..applyWater(20)
          ..applyPoison(20, 0)
          ..applyFrost(20);
      }
      double hpTotal() => engine.blocks
          .where((b) => !b.isCenterEmpty)
          .fold(0.0, (s, b) => s + b.health!.currentHp);
      final before = hpTotal();
      if (cast) expect(engine.castFusion(), isTrue);
      for (int i = 0; i < 130; i++) {
        engine.update(0.05);
      }
      final lost = (before - hpTotal()) / engine.fusionDamage;
      engine.dispose();
      return lost;
    }

    final damage = <ElementType, double>{
      for (final recipe in ElementData.fusionElements)
        recipe.type: run(recipe, cast: true) - run(recipe, cast: false),
    };
    // ignore: avoid_print
    print(
      'FUSION_BUDGET_fD: '
      '${damage.map((k, v) => MapEntry(k.name, v.toStringAsFixed(1)))}',
    );
    final values = [
      for (final e in damage.entries)
        if (e.key != ElementType.acidMelt && e.key != ElementType.superconductor)
          e.value,
    ]..sort();
    expect(values.first, greaterThan(0));
    expect(values.last / values.first, lessThan(2.5), reason: '$damage');
  });
}
