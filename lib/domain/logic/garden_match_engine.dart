import 'dart:math';

import '../models/garden_models.dart';

class StepResolution {
  const StepResolution({
    required this.clearedPieces,
    required this.damagedCrates,
    required this.spawnedPowerUps,
    required this.newGrassCells,
    required this.comboStep,
    required this.rainbowSpawnedAt,
  });

  final Map<GridPos, GardenPiece> clearedPieces;
  final Set<GridPos> damagedCrates;
  final Map<GridPos, GardenPiece> spawnedPowerUps;
  final Set<GridPos> newGrassCells;
  final int comboStep;
  final GridPos? rainbowSpawnedAt;

  bool get hadAction => clearedPieces.isNotEmpty || damagedCrates.isNotEmpty;
}

class FallStep {
  const FallStep({
    required this.piece,
    required this.fromRow,
    required this.toRow,
    required this.col,
  });

  final GardenPiece piece;
  final int fromRow;
  final int toRow;
  final int col;
}

/// Gardenscapes-style Match-3 engine supporting shaped boards, 1-2 layer wooden
/// crates, grass spreading, Firecracker/Bomb/Rainbow Blast power-ups, and
/// power-up + power-up mega combos.
class GardenMatchEngine {
  GardenMatchEngine({required this.definition, Random? random})
      : _random = random ?? Random() {
    rows = definition.rows;
    cols = definition.cols;
    _grid = List.generate(rows, (_) => List<GardenPiece?>.filled(cols, null));
    _grass = List.generate(rows, (_) => List<bool>.filled(cols, false));
    goals = definition.goals.map((g) => g.clone()).toList();
    movesLeft = definition.moves;
    _initializeBoard();
  }

  final LevelDefinition definition;
  final Random _random;

  late final int rows;
  late final int cols;
  late List<List<GardenPiece?>> _grid;
  late List<List<bool>> _grass;
  late List<LevelGoal> goals;

  int movesLeft = 0;
  int _nextId = 1;

  /// Charges from 0 to 100 as power-ups detonate; at 100 spawns a Rainbow Blast!
  int rainbowCharge = 0;

  static const List<PieceType> _playableTypes = [
    PieceType.apple,
    PieceType.pear,
    PieceType.drop,
    PieceType.flower,
    PieceType.leaf,
  ];

  bool isHole(int r, int c) => definition.holes.contains(GridPos(r, c));

  bool isActiveCell(int r, int c) =>
      r >= 0 && r < rows && c >= 0 && c < cols && !isHole(r, c);

  GardenPiece? pieceAt(int r, int c) => isActiveCell(r, c) ? _grid[r][c] : null;

  GardenPiece? pieceAtPos(GridPos p) => pieceAt(p.row, p.col);

  bool hasGrass(int r, int c) => isActiveCell(r, c) && _grass[r][c];

  bool get isWon => goals.every((g) => g.isComplete);

  bool get isLost => !isWon && movesLeft <= 0;

  void addExtraMoves(int extra) {
    movesLeft += extra;
  }

  GardenPiece _createPiece(
    PieceType type, {
    PowerUpType powerUp = PowerUpType.none,
    int crateHp = 0,
  }) {
    return GardenPiece(
      id: _nextId++,
      type: type,
      powerUp: powerUp,
      crateHp: crateHp,
    );
  }

  PieceType _randomPlayable([Set<PieceType> exclude = const {}]) {
    final pool =
        _playableTypes.where((t) => !exclude.contains(t)).toList(growable: false);
    return pool[_random.nextInt(pool.length)];
  }

  void _initializeBoard() {
    for (final gPos in definition.initialGrass) {
      if (isActiveCell(gPos.row, gPos.col)) {
        _grass[gPos.row][gPos.col] = true;
      }
    }

    int attempts = 0;
    do {
      attempts++;
      for (int r = 0; r < rows; r++) {
        for (int c = 0; c < cols; c++) {
          if (isHole(r, c)) {
            _grid[r][c] = null;
            continue;
          }
          final crateHp = definition.crates[GridPos(r, c)];
          if (crateHp != null && crateHp > 0) {
            _grid[r][c] = _createPiece(PieceType.crate, crateHp: crateHp);
            continue;
          }
          final ex = <PieceType>{};
          if (c >= 2 &&
              _grid[r][c - 1] != null &&
              !_grid[r][c - 1]!.isObstacle &&
              _grid[r][c - 1]!.type == _grid[r][c - 2]?.type) {
            ex.add(_grid[r][c - 1]!.type);
          }
          if (r >= 2 &&
              _grid[r - 1][c] != null &&
              !_grid[r - 1][c]!.isObstacle &&
              _grid[r - 1][c]!.type == _grid[r - 2][c]?.type) {
            ex.add(_grid[r - 1][c]!.type);
          }
          _grid[r][c] = _createPiece(_randomPlayable(ex));
        }
      }
    } while (findValidMove() == null && attempts < 20);
  }

  bool canSwap(GridPos a, GridPos b) {
    if (!a.isAdjacentTo(b)) return false;
    final pa = pieceAtPos(a);
    final pb = pieceAtPos(b);
    if (pa == null || pb == null || pa.isObstacle || pb.isObstacle) {
      return false;
    }
    if (pa.isPowerUp || pb.isPowerUp) return true;

    _swapRaw(a, b);
    final hasMatch = _findMatchGroups().isNotEmpty;
    _swapRaw(a, b);
    return hasMatch;
  }

  void _swapRaw(GridPos a, GridPos b) {
    final tmp = _grid[a.row][a.col];
    _grid[a.row][a.col] = _grid[b.row][b.col];
    _grid[b.row][b.col] = tmp;
  }

  /// Executes a validated swap and returns the first resolution wave.
  StepResolution performSwap(GridPos a, GridPos b) {
    _swapRaw(a, b);
    if (movesLeft > 0) movesLeft--;

    final pa = pieceAtPos(a)!;
    final pb = pieceAtPos(b)!;

    // 1. Power-Up + Power-Up Mega Combo!
    if (pa.isPowerUp && pb.isPowerUp) {
      return _resolvePowerCombo(a, b, pa, pb);
    }

    // 2. Rainbow Blast + regular piece clears all pieces of that type!
    if (pa.powerUp == PowerUpType.rainbowBlast ||
        pb.powerUp == PowerUpType.rainbowBlast) {
      final targetType =
          pa.powerUp == PowerUpType.rainbowBlast ? pb.type : pa.type;
      final toClear = <GridPos>{a, b};
      for (int r = 0; r < rows; r++) {
        for (int c = 0; c < cols; c++) {
          if (_grid[r][c]?.type == targetType) {
            toClear.add(GridPos(r, c));
          }
        }
      }
      return _executeClearSet(toClear, const {}, comboStep: 1);
    }

    // 3. Single power-up swapped directly
    final groups = _findMatchGroups(anchor: b);
    if (groups.isEmpty && (pa.isPowerUp || pb.isPowerUp)) {
      final toClear = <GridPos>{};
      if (pa.isPowerUp) toClear.add(a);
      if (pb.isPowerUp) toClear.add(b);
      return _executeClearSet(toClear, const {}, comboStep: 1);
    }

    // 4. Normal match wave
    return resolveBoardMatches(comboStep: 1, anchor: b);
  }

  StepResolution _resolvePowerCombo(
    GridPos a,
    GridPos b,
    GardenPiece pa,
    GardenPiece pb,
  ) {
    final clearSet = <GridPos>{a, b};
    final hasRainbow = pa.powerUp == PowerUpType.rainbowBlast ||
        pb.powerUp == PowerUpType.rainbowBlast;

    if (hasRainbow) {
      // Clear entire board!
      for (int r = 0; r < rows; r++) {
        for (int c = 0; c < cols; c++) {
          if (isActiveCell(r, c) && _grid[r][c] != null) {
            clearSet.add(GridPos(r, c));
          }
        }
      }
    } else if (pa.powerUp == PowerUpType.bomb &&
        pb.powerUp == PowerUpType.bomb) {
      // Giant 7x7 blast
      for (int dr = -3; dr <= 3; dr++) {
        for (int dc = -3; dc <= 3; dc++) {
          if (dr.abs() + dc.abs() <= 4 && isActiveCell(b.row + dr, b.col + dc)) {
            clearSet.add(GridPos(b.row + dr, b.col + dc));
          }
        }
      }
    } else {
      // Firecracker + Firecracker or Firecracker + Bomb: 3 rows + 3 cols sweep!
      for (int d = -1; d <= 1; d++) {
        for (int c = 0; c < cols; c++) {
          if (isActiveCell(b.row + d, c)) clearSet.add(GridPos(b.row + d, c));
        }
        for (int r = 0; r < rows; r++) {
          if (isActiveCell(r, b.col + d)) clearSet.add(GridPos(r, b.col + d));
        }
      }
    }
    return _executeClearSet(clearSet, const {}, comboStep: 1);
  }

  /// Uses a Shovel booster on a single tile or crate without costing a move.
  StepResolution useShovel(GridPos pos) {
    final target = pieceAtPos(pos);
    if (target == null) {
      return const StepResolution(
        clearedPieces: {},
        damagedCrates: {},
        spawnedPowerUps: {},
        newGrassCells: {},
        comboStep: 1,
        rainbowSpawnedAt: null,
      );
    }
    if (target.isObstacle && target.crateHp > 1) {
      _grid[pos.row][pos.col] = target.copyWith(crateHp: target.crateHp - 1);
      return StepResolution(
        clearedPieces: const {},
        damagedCrates: {pos},
        spawnedPowerUps: const {},
        newGrassCells: const {},
        comboStep: 1,
        rainbowSpawnedAt: null,
      );
    }
    return _executeClearSet({pos}, const {}, comboStep: 1);
  }

  StepResolution resolveBoardMatches({required int comboStep, GridPos? anchor}) {
    final groups = _findMatchGroups(anchor: anchor);
    if (groups.isEmpty) {
      return StepResolution(
        clearedPieces: const {},
        damagedCrates: const {},
        spawnedPowerUps: const {},
        newGrassCells: const {},
        comboStep: comboStep,
        rainbowSpawnedAt: null,
      );
    }

    final initialClear = <GridPos>{};
    final spawns = <GridPos, GardenPiece>{};

    for (final g in groups) {
      initialClear.addAll(g.cells);
      if (g.spawnPowerUp != PowerUpType.none && g.spawnPos != null) {
        spawns[g.spawnPos!] = _createPiece(g.type, powerUp: g.spawnPowerUp);
      }
    }

    return _executeClearSet(initialClear, spawns, comboStep: comboStep);
  }

  StepResolution _executeClearSet(
    Set<GridPos> initialClear,
    Map<GridPos, GardenPiece> spawns, {
    required int comboStep,
  }) {
    final clearSet = <GridPos>{...initialClear};
    final processedPowerUps = <GridPos>{};
    final queue = <GridPos>[...initialClear];
    int powerUpsDetonated = 0;

    while (queue.isNotEmpty) {
      final pos = queue.removeLast();
      final p = pieceAtPos(pos);
      if (p == null || !p.isPowerUp || processedPowerUps.contains(pos)) continue;
      processedPowerUps.add(pos);
      powerUpsDetonated++;

      if (p.powerUp == PowerUpType.firecracker) {
        const offsets = [
          GridPos(0, 0),
          GridPos(1, 0),
          GridPos(-1, 0),
          GridPos(0, 1),
          GridPos(0, -1),
        ];
        for (final off in offsets) {
          final nr = pos.row + off.row;
          final nc = pos.col + off.col;
          final target = GridPos(nr, nc);
          if (isActiveCell(nr, nc) && _grid[nr][nc] != null && clearSet.add(target)) {
            queue.add(target);
          }
        }
      } else if (p.powerUp == PowerUpType.bomb) {
        for (int dr = -2; dr <= 2; dr++) {
          for (int dc = -2; dc <= 2; dc++) {
            if (dr.abs() + dc.abs() > 3) continue;
            final nr = pos.row + dr;
            final nc = pos.col + dc;
            final target = GridPos(nr, nc);
            if (isActiveCell(nr, nc) && _grid[nr][nc] != null && clearSet.add(target)) {
              queue.add(target);
            }
          }
        }
      }
    }

    // Damage crates adjacent to matched non-obstacle cells
    final damagedCrates = <GridPos>{};
    const dirs = [GridPos(1, 0), GridPos(-1, 0), GridPos(0, 1), GridPos(0, -1)];
    for (final pos in initialClear) {
      for (final d in dirs) {
        final nr = pos.row + d.row;
        final nc = pos.col + d.col;
        final adj = GridPos(nr, nc);
        final adjPiece = pieceAt(nr, nc);
        if (adjPiece != null && adjPiece.isObstacle && !clearSet.contains(adj)) {
          damagedCrates.add(adj);
        }
      }
    }

    // Check grass spreading: if any cleared cell sits on grass, spread grass!
    final spreadGrass = clearSet.any((p) => hasGrass(p.row, p.col));
    final newGrassCells = <GridPos>{};
    if (spreadGrass) {
      for (final pos in clearSet) {
        if (!_grass[pos.row][pos.col]) {
          _grass[pos.row][pos.col] = true;
          newGrassCells.add(pos);
          _decrementGrassGoal();
        }
      }
    }

    final clearedPieces = <GridPos, GardenPiece>{};

    // Process direct clears
    for (final pos in clearSet) {
      final p = _grid[pos.row][pos.col];
      if (p == null) continue;
      if (p.isObstacle && p.crateHp > 1) {
        _grid[pos.row][pos.col] = p.copyWith(crateHp: p.crateHp - 1);
        damagedCrates.add(pos);
      } else {
        clearedPieces[pos] = p;
        _grid[pos.row][pos.col] = null;
        _decrementPieceGoal(p.type);
      }
    }

    // Process adjacent crate damage
    for (final pos in damagedCrates) {
      final p = _grid[pos.row][pos.col];
      if (p == null || !p.isObstacle) continue;
      if (p.crateHp > 1) {
        _grid[pos.row][pos.col] = p.copyWith(crateHp: p.crateHp - 1);
      } else {
        clearedPieces[pos] = p;
        _grid[pos.row][pos.col] = null;
        _decrementPieceGoal(PieceType.crate);
      }
    }

    // Place newly created power-ups
    for (final entry in spawns.entries) {
      _grid[entry.key.row][entry.key.col] = entry.value;
    }

    // Charge Rainbow Blast meter
    GridPos? rainbowSpawnedAt;
    if (powerUpsDetonated > 0) {
      rainbowCharge = (rainbowCharge + powerUpsDetonated * 34).clamp(0, 100);
      if (rainbowCharge >= 100) {
        rainbowCharge = 0;
        rainbowSpawnedAt = _spawnRainbowOnBoard();
      }
    }

    return StepResolution(
      clearedPieces: clearedPieces,
      damagedCrates: damagedCrates,
      spawnedPowerUps: spawns,
      newGrassCells: newGrassCells,
      comboStep: comboStep,
      rainbowSpawnedAt: rainbowSpawnedAt,
    );
  }

  GridPos? _spawnRainbowOnBoard() {
    final candidates = <GridPos>[];
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final p = _grid[r][c];
        if (p != null && !p.isObstacle && !p.isPowerUp) {
          candidates.add(GridPos(r, c));
        }
      }
    }
    if (candidates.isEmpty) return null;
    final chosen = candidates[_random.nextInt(candidates.length)];
    final existing = _grid[chosen.row][chosen.col]!;
    _grid[chosen.row][chosen.col] =
        existing.copyWith(powerUp: PowerUpType.rainbowBlast);
    return chosen;
  }

  void _decrementPieceGoal(PieceType type) {
    for (final g in goals) {
      if (!g.isGrassGoal && g.pieceType == type && g.remaining > 0) {
        g.remaining--;
      }
    }
  }

  void _decrementGrassGoal() {
    for (final g in goals) {
      if (g.isGrassGoal && g.remaining > 0) {
        g.remaining--;
      }
    }
  }

  List<FallStep> applyGravityAndRefill() {
    final steps = <FallStep>[];

    for (int c = 0; c < cols; c++) {
      // Drop movable pieces downward around holes and fixed crates
      for (int r = rows - 1; r >= 0; r--) {
        if (!isActiveCell(r, c) || _grid[r][c] != null) continue;
        // Look upward for a movable piece
        int src = r - 1;
        while (src >= 0) {
          if (isActiveCell(src, c)) {
            final p = _grid[src][c];
            if (p != null) {
              if (p.isObstacle) {
                break; // Crates don't fall
              }
              _grid[r][c] = p;
              _grid[src][c] = null;
              steps.add(FallStep(piece: p, fromRow: src, toRow: r, col: c));
              break;
            }
          }
          src--;
        }
      }

      // Refill remaining empty active cells from top
      int spawnOffset = 1;
      for (int r = rows - 1; r >= 0; r--) {
        if (!isActiveCell(r, c) || _grid[r][c] != null) continue;
        final fresh = _createPiece(_randomPlayable());
        _grid[r][c] = fresh;
        steps.add(
          FallStep(piece: fresh, fromRow: -spawnOffset, toRow: r, col: c),
        );
        spawnOffset++;
      }
    }

    return steps;
  }

  List<_MatchGroup> _findMatchGroups({GridPos? anchor}) {
    final runs = <({List<GridPos> cells, PieceType type})>[];

    // Horizontal
    for (int r = 0; r < rows; r++) {
      int c = 0;
      while (c < cols) {
        final p = pieceAt(r, c);
        if (p == null || p.isObstacle) {
          c++;
          continue;
        }
        int end = c + 1;
        while (end < cols &&
            pieceAt(r, end) != null &&
            !pieceAt(r, end)!.isObstacle &&
            pieceAt(r, end)!.type == p.type) {
          end++;
        }
        if (end - c >= 3) {
          runs.add((
            cells: [for (int i = c; i < end; i++) GridPos(r, i)],
            type: p.type,
          ));
        }
        c = end;
      }
    }

    // Vertical
    for (int c = 0; c < cols; c++) {
      int r = 0;
      while (r < rows) {
        final p = pieceAt(r, c);
        if (p == null || p.isObstacle) {
          r++;
          continue;
        }
        int end = r + 1;
        while (end < rows &&
            pieceAt(end, c) != null &&
            !pieceAt(end, c)!.isObstacle &&
            pieceAt(end, c)!.type == p.type) {
          end++;
        }
        if (end - r >= 3) {
          runs.add((
            cells: [for (int i = r; i < end; i++) GridPos(i, c)],
            type: p.type,
          ));
        }
        r = end;
      }
    }

    if (runs.isEmpty) return const [];

    final used = List<bool>.filled(runs.length, false);
    final groups = <_MatchGroup>[];

    for (int i = 0; i < runs.length; i++) {
      if (used[i]) continue;
      used[i] = true;
      final type = runs[i].type;
      final merged = <GridPos>{...runs[i].cells};

      bool changed = true;
      while (changed) {
        changed = false;
        for (int j = 0; j < runs.length; j++) {
          if (used[j] || runs[j].type != type) continue;
          if (runs[j].cells.any(merged.contains)) {
            used[j] = true;
            merged.addAll(runs[j].cells);
            changed = true;
          }
        }
      }

      PowerUpType spawn = PowerUpType.none;
      if (merged.length >= 5) {
        spawn = PowerUpType.bomb;
      } else if (merged.length == 4) {
        spawn = PowerUpType.firecracker;
      }

      GridPos? spawnPos;
      if (spawn != PowerUpType.none) {
        if (anchor != null && merged.contains(anchor)) {
          spawnPos = anchor;
        } else {
          final sorted = merged.toList()
            ..sort((a, b) =>
                a.row != b.row ? a.row.compareTo(b.row) : a.col.compareTo(b.col));
          spawnPos = sorted[sorted.length ~/ 2];
        }
      }

      groups.add(
        _MatchGroup(
          cells: merged,
          type: type,
          spawnPowerUp: spawn,
          spawnPos: spawnPos,
        ),
      );
    }

    return groups;
  }

  (GridPos, GridPos)? findValidMove() {
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final a = GridPos(r, c);
        if (c + 1 < cols && canSwap(a, GridPos(r, c + 1))) {
          return (a, GridPos(r, c + 1));
        }
        if (r + 1 < rows && canSwap(a, GridPos(r + 1, c))) {
          return (a, GridPos(r + 1, c));
        }
      }
    }
    return null;
  }

  void shuffleMovablePieces() {
    final positions = <GridPos>[];
    final pieces = <GardenPiece>[];
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final p = pieceAt(r, c);
        if (p != null && !p.isObstacle) {
          positions.add(GridPos(r, c));
          pieces.add(p);
        }
      }
    }
    for (int attempt = 0; attempt < 25; attempt++) {
      pieces.shuffle(_random);
      for (int i = 0; i < positions.length; i++) {
        _grid[positions[i].row][positions[i].col] = pieces[i];
      }
      if (_findMatchGroups().isEmpty && findValidMove() != null) return;
    }
  }
}

class _MatchGroup {
  const _MatchGroup({
    required this.cells,
    required this.type,
    required this.spawnPowerUp,
    this.spawnPos,
  });

  final Set<GridPos> cells;
  final PieceType type;
  final PowerUpType spawnPowerUp;
  final GridPos? spawnPos;
}
