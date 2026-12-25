import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:garden_bloom/domain/logic/garden_match_engine.dart';
import 'package:garden_bloom/domain/logic/level_catalog.dart';
import 'package:garden_bloom/domain/models/garden_models.dart';

void main() {
  group('GardenMatchEngine', () {
    test('initializes level 1 with corner holes and at least one valid move', () {
      final def = LevelCatalog.getLevel(1);
      final engine = GardenMatchEngine(definition: def, random: Random(7));

      expect(engine.isHole(0, 0), isTrue);
      expect(engine.isHole(6, 6), isTrue);
      expect(engine.isActiveCell(3, 3), isTrue);
      expect(engine.findValidMove(), isNotNull);
    });

    test('level 2 places wooden crates and shovel breaks single-layer crate', () {
      final def = LevelCatalog.getLevel(2);
      final engine = GardenMatchEngine(definition: def, random: Random(11));

      expect(engine.pieceAt(3, 3)?.type, PieceType.crate);
      final crateGoalBefore =
          engine.goals.firstWhere((g) => g.pieceType == PieceType.crate).remaining;

      final res = engine.useShovel(const GridPos(3, 3));
      expect(res.clearedPieces.containsKey(const GridPos(3, 3)), isTrue);
      expect(
        engine.goals.firstWhere((g) => g.pieceType == PieceType.crate).remaining,
        crateGoalBefore - 1,
      );
    });

    test('level 4 two-layer crate takes two shovel hits to break', () {
      final def = LevelCatalog.getLevel(4);
      final engine = GardenMatchEngine(definition: def, random: Random(15));

      expect(engine.pieceAt(3, 3)?.crateHp, 2);

      // First hit reduces HP to 1
      final hit1 = engine.useShovel(const GridPos(3, 3));
      expect(hit1.damagedCrates, contains(const GridPos(3, 3)));
      expect(engine.pieceAt(3, 3)?.crateHp, 1);

      // Second hit breaks crate
      final hit2 = engine.useShovel(const GridPos(3, 3));
      expect(hit2.clearedPieces.containsKey(const GridPos(3, 3)), isTrue);
      expect(engine.pieceAt(3, 3), isNull);
    });

    test('addExtraMoves increases remaining moves cleanly', () {
      final def = LevelCatalog.getLevel(1);
      final engine = GardenMatchEngine(definition: def, random: Random(3));
      final initial = engine.movesLeft;

      engine.addExtraMoves(5);
      expect(engine.movesLeft, initial + 5);
    });
  });
}
