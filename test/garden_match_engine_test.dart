import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:garden_bloom/domain/logic/garden_match_engine.dart';
import 'package:garden_bloom/domain/logic/level_catalog.dart';
import 'package:garden_bloom/domain/models/garden_models.dart';

void main() {
  group('GardenMatchEngine (Levels 1-10 + Boosters)', () {
    test('level 1 initializes with corner holes and a valid move', () {
      final engine = GardenMatchEngine(
        definition: LevelCatalog.getLevel(1),
        random: Random(7),
      );
      expect(engine.isHole(0, 0), isTrue);
      expect(engine.isHole(6, 7), isTrue);
      expect(engine.findValidMove(), isNotNull);
    });

    test('level 5 places crystalline ice and shovel shatters ice', () {
      final engine = GardenMatchEngine(
        definition: LevelCatalog.getLevel(5),
        random: Random(11),
      );
      expect(engine.hasIce(2, 2), isTrue);
      final before = engine.goals.firstWhere((g) => g.kind == GoalKind.ice).remaining;

      final res = engine.useShovel(const GridPos(2, 2));
      expect(res.shatteredIce, contains(const GridPos(2, 2)));
      expect(engine.hasIce(2, 2), isFalse);
      expect(
        engine.goals.firstWhere((g) => g.kind == GoalKind.ice).remaining,
        before - 1,
      );
    });

    test('level 6 hides garden gnomes under grass and rake uncovers them', () {
      final engine = GardenMatchEngine(
        definition: LevelCatalog.getLevel(6),
        random: Random(13),
      );
      expect(engine.hasGnomeCover(2, 2), isTrue);
      expect(engine.hasHiddenGnome(2, 2), isTrue);

      final res = engine.useRake(const GridPos(2, 2));
      expect(res.foundGnomes, contains(const GridPos(2, 2)));
      expect(engine.hasHiddenGnome(2, 2), isFalse);
    });

    test('level 7 places lemonade glasses and tracks lemonade goal', () {
      final engine = GardenMatchEngine(
        definition: LevelCatalog.getLevel(7),
        random: Random(19),
      );
      expect(engine.pieceAt(0, 2)?.isLemonade, isTrue);
      expect(engine.hasLemonadeGoal, isTrue);
    });

    test('level 8 two-layer crate takes two shovel hits to break', () {
      final engine = GardenMatchEngine(
        definition: LevelCatalog.getLevel(8),
        random: Random(15),
      );
      expect(engine.pieceAt(2, 3)?.crateHp, 2);

      final hit1 = engine.useShovel(const GridPos(2, 3));
      expect(hit1.damagedCrates, contains(const GridPos(2, 3)));
      expect(engine.pieceAt(2, 3)?.crateHp, 1);

      final hit2 = engine.useShovel(const GridPos(2, 3));
      expect(hit2.clearedPieces.containsKey(const GridPos(2, 3)), isTrue);
      expect(engine.pieceAt(2, 3), isNull);
    });
  });
}
