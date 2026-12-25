import 'package:flutter/foundation.dart';

enum PieceType {
  apple,
  pear,
  drop,
  flower,
  leaf,
  crate,
}

enum PowerUpType {
  none,
  firecracker,
  bomb,
  rainbowBlast,
}

@immutable
class GridPos {
  const GridPos(this.row, this.col);

  final int row;
  final int col;

  bool isAdjacentTo(GridPos other) {
    return (row - other.row).abs() + (col - other.col).abs() == 1;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GridPos && other.row == row && other.col == col);

  @override
  int get hashCode => Object.hash(row, col);

  @override
  String toString() => 'GridPos($row, $col)';
}

@immutable
class GardenPiece {
  const GardenPiece({
    required this.id,
    required this.type,
    this.powerUp = PowerUpType.none,
    this.crateHp = 0,
  });

  final int id;
  final PieceType type;
  final PowerUpType powerUp;

  /// Used when [type] == [PieceType.crate] (1 = wood box, 2 = reinforced box).
  final int crateHp;

  bool get isObstacle => type == PieceType.crate;
  bool get isPowerUp => powerUp != PowerUpType.none;

  GardenPiece copyWith({
    int? id,
    PieceType? type,
    PowerUpType? powerUp,
    int? crateHp,
  }) {
    return GardenPiece(
      id: id ?? this.id,
      type: type ?? this.type,
      powerUp: powerUp ?? this.powerUp,
      crateHp: crateHp ?? this.crateHp,
    );
  }
}

class LevelGoal {
  LevelGoal({
    this.pieceType,
    this.isGrassGoal = false,
    required this.target,
    int? remaining,
  }) : remaining = remaining ?? target;

  final PieceType? pieceType;
  final bool isGrassGoal;
  final int target;
  int remaining;

  bool get isComplete => remaining <= 0;

  LevelGoal clone() => LevelGoal(
        pieceType: pieceType,
        isGrassGoal: isGrassGoal,
        target: target,
        remaining: remaining,
      );
}

class LevelDefinition {
  const LevelDefinition({
    required this.levelNumber,
    required this.rows,
    required this.cols,
    required this.moves,
    required this.goals,
    this.holes = const {},
    this.crates = const {},
    this.initialGrass = const {},
    this.tip,
  });

  final int levelNumber;
  final int rows;
  final int cols;
  final int moves;
  final List<LevelGoal> goals;
  final Set<GridPos> holes;

  /// Map of crate coordinates to HP (1 or 2).
  final Map<GridPos, int> crates;
  final Set<GridPos> initialGrass;
  final String? tip;
}

class GardenStyleOption {
  const GardenStyleOption({
    required this.name,
    required this.primaryHex,
    required this.accentHex,
  });

  final String name;
  final int primaryHex;
  final int accentHex;
}

class GardenTask {
  const GardenTask({
    required this.id,
    required this.title,
    required this.storyIntro,
    required this.storyComplete,
    required this.starCost,
    required this.mapX,
    required this.mapY,
    required this.styles,
  });

  final String id;
  final String title;
  final String storyIntro;
  final String storyComplete;
  final int starCost;

  /// Normalized coordinates (0.0 to 1.0) on the isometric garden illustration.
  final double mapX;
  final double mapY;
  final List<GardenStyleOption> styles;
}

class ShopItem {
  const ShopItem({
    required this.sku,
    required this.title,
    required this.subtitle,
    required this.fallbackPrice,
    this.coins = 0,
    this.shovels = 0,
    this.unlimitedLivesHours = 0,
    this.removesAds = false,
    this.badge,
  });

  final String sku;
  final String title;
  final String subtitle;
  final String fallbackPrice;
  final int coins;
  final int shovels;
  final int unlimitedLivesHours;
  final bool removesAds;
  final String? badge;
}
