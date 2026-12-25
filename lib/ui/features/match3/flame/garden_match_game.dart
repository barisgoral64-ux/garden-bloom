import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/logic/garden_match_engine.dart';
import '../../../../domain/models/garden_models.dart';

/// FlameGame hosting the Gardenscapes-style Match-3 board with 3D shaded gems,
/// squish-and-bounce landings, shockwaves, wood splinters, lightning beams, and screen shake.
class GardenMatchGame extends FlameGame {
  GardenMatchGame({
    required this.engine,
    required this.onStateChanged,
    required this.onBoosterConsumed,
  });

  final GardenMatchEngine engine;
  final VoidCallback onStateChanged;
  final Future<void> Function(BoosterType booster) onBoosterConsumed;

  late final GardenBoardComponent board;

  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    board = GardenBoardComponent(
      engine: engine,
      onStateChanged: onStateChanged,
      onBoosterConsumed: onBoosterConsumed,
    );
    add(board);
    _layout(size);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (isLoaded) _layout(size);
  }

  void _layout(Vector2 viewport) {
    final side = min(viewport.x - 8, viewport.y - 12).clamp(210.0, 520.0);
    board.resizeBoard(side, Vector2(viewport.x / 2, viewport.y / 2));
  }

  void setActiveBooster(BoosterType? booster) {
    if (isLoaded) board.activeBooster = booster;
  }

  void shuffleBoard() {
    if (isLoaded) board.shuffleWithAnimation();
  }

  void refreshAfterExtraMoves() => onStateChanged();
}

class _Spark {
  _Spark({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.color,
    required this.radius,
  });
  double x, y, vx, vy;
  final Color color;
  final double radius;
  double t = 0;
  static const double dur = 0.46;
}

class _ShockRing {
  _ShockRing({
    required this.x,
    required this.y,
    required this.maxR,
    required this.color,
  });
  final double x, y, maxR;
  final Color color;
  double t = 0;
  static const double dur = 0.34;
}

class _WoodSplinter {
  _WoodSplinter({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.rot,
    required this.vr,
  });
  double x, y, vx, vy, rot;
  final double vr;
  double t = 0;
  static const double dur = 0.5;
}

class _Callout {
  _Callout({required this.x, required this.y, required this.text});
  final double x;
  double y;
  final String text;
  double t = 0;
  static const double dur = 0.88;
}

class _PieceVis {
  _PieceVis({required this.x, required this.y})
      : sx = x,
        sy = y,
        tx = x,
        ty = y;
  double x, y, sx, sy, tx, ty;
  double t = 1.0;
  double dur = 0.14;
  double scale = 0.35;
  double squish = 0.0;

  void moveTo(double nx, double ny, {double duration = 0.14, bool bounce = false}) {
    sx = x;
    sy = y;
    tx = nx;
    ty = ny;
    t = 0.0;
    dur = duration;
    if (bounce) squish = 1.0;
  }
}

class GardenBoardComponent extends PositionComponent
    with TapCallbacks, DragCallbacks {
  GardenBoardComponent({
    required this.engine,
    required this.onStateChanged,
    required this.onBoosterConsumed,
  }) : super(anchor: Anchor.center);

  final GardenMatchEngine engine;
  final VoidCallback onStateChanged;
  final Future<void> Function(BoosterType booster) onBoosterConsumed;

  final Map<int, _PieceVis> _vis = {};
  final List<_Spark> _sparks = [];
  final List<_ShockRing> _rings = [];
  final List<_WoodSplinter> _splinters = [];
  final List<_Callout> _callouts = [];
  final Random _rng = Random();

  double _cell = 42.0;
  double _clock = 0.0;
  double _shakeTime = 0.0;
  double _shakeMag = 0.0;
  bool _isBusy = false;
  BoosterType? activeBooster;

  GridPos? _selected;
  GridPos? _dragStartCell;
  Vector2? _dragOrigin;
  bool _dragSwapped = false;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _syncSnap();
  }

  void resizeBoard(double side, Vector2 center) {
    size = Vector2.all(side);
    position = center;
    _cell = side / max(engine.rows, engine.cols);
    _syncSnap();
  }

  Offset _center(int r, int c) => Offset((c + 0.5) * _cell, (r + 0.5) * _cell);

  void _syncSnap() {
    _vis.clear();
    for (int r = 0; r < engine.rows; r++) {
      for (int c = 0; c < engine.cols; c++) {
        final p = engine.pieceAt(r, c);
        if (p == null) continue;
        final ctr = _center(r, c);
        _vis[p.id] = _PieceVis(x: ctr.dx, y: ctr.dy)..scale = 1.0;
      }
    }
  }

  void shuffleWithAnimation() {
    if (_isBusy) return;
    engine.shuffleMovablePieces();
    for (int r = 0; r < engine.rows; r++) {
      for (int c = 0; c < engine.cols; c++) {
        final p = engine.pieceAt(r, c);
        if (p == null) continue;
        final ctr = _center(r, c);
        _vis[p.id]?.moveTo(ctr.dx, ctr.dy, duration: 0.24, bounce: true);
      }
    }
    HapticFeedback.lightImpact();
  }

  GridPos? _localToCell(Vector2 local) {
    final c = (local.x / _cell).floor();
    final r = (local.y / _cell).floor();
    return engine.isActiveCell(r, c) ? GridPos(r, c) : null;
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (_isBusy || engine.isWon || engine.isLost) return;
    final hit = _localToCell(event.localPosition);
    if (hit == null) return;

    if (activeBooster == BoosterType.shovel) {
      _runShovel(hit);
      return;
    }
    if (activeBooster == BoosterType.rake) {
      _runRake(hit);
      return;
    }

    final piece = engine.pieceAtPos(hit);
    if (piece == null || piece.isObstacle || engine.hasIce(hit.row, hit.col)) {
      return;
    }

    if (_selected == null) {
      _selected = hit;
      HapticFeedback.selectionClick();
    } else if (_selected == hit) {
      _selected = null;
    } else if (_selected!.isAdjacentTo(hit)) {
      final first = _selected!;
      _selected = null;
      _runSwap(first, hit, freeGlove: activeBooster == BoosterType.glove);
    } else {
      _selected = hit;
      HapticFeedback.selectionClick();
    }
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (_isBusy ||
        activeBooster == BoosterType.shovel ||
        activeBooster == BoosterType.rake ||
        engine.isWon ||
        engine.isLost) {
      return;
    }
    _dragOrigin = event.localPosition.clone();
    _dragStartCell = _localToCell(event.localPosition);
    _dragSwapped = false;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    if (_isBusy || _dragSwapped || _dragStartCell == null || _dragOrigin == null) {
      return;
    }
    final delta = event.localEndPosition - _dragOrigin!;
    if (delta.length < _cell * 0.3) return;

    int nr = _dragStartCell!.row;
    int nc = _dragStartCell!.col;
    if (delta.x.abs() > delta.y.abs()) {
      nc += delta.x > 0 ? 1 : -1;
    } else {
      nr += delta.y > 0 ? 1 : -1;
    }
    if (!engine.isActiveCell(nr, nc)) return;

    _dragSwapped = true;
    _selected = null;
    _runSwap(
      _dragStartCell!,
      GridPos(nr, nc),
      freeGlove: activeBooster == BoosterType.glove,
    );
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _dragStartCell = null;
    _dragOrigin = null;
    _dragSwapped = false;
  }

  void _shake(double mag, double dur) {
    _shakeMag = max(_shakeMag, mag);
    _shakeTime = max(_shakeTime, dur);
  }

  Future<void> _runShovel(GridPos pos) async {
    _isBusy = true;
    activeBooster = null;
    await onBoosterConsumed(BoosterType.shovel);
    HapticFeedback.mediumImpact();

    final res = engine.useShovel(pos);
    _emitJuice(res);
    onStateChanged();
    await Future<void>.delayed(const Duration(milliseconds: 160));
    await _gravityLoop(startCombo: 2);
    _isBusy = false;
  }

  Future<void> _runRake(GridPos pos) async {
    _isBusy = true;
    activeBooster = null;
    await onBoosterConsumed(BoosterType.rake);
    HapticFeedback.heavyImpact();
    _shake(9, 0.28);

    final res = engine.useRake(pos);
    _emitJuice(res);
    onStateChanged();
    await Future<void>.delayed(const Duration(milliseconds: 170));
    await _gravityLoop(startCombo: 2);
    _isBusy = false;
  }

  Future<void> _runSwap(GridPos a, GridPos b, {bool freeGlove = false}) async {
    final pa = engine.pieceAtPos(a);
    final pb = engine.pieceAtPos(b);
    if (pa == null ||
        pb == null ||
        pa.isObstacle ||
        pb.isObstacle ||
        engine.hasIce(a.row, a.col) ||
        engine.hasIce(b.row, b.col)) {
      return;
    }

    _isBusy = true;
    final ca = _center(a.row, a.col);
    final cb = _center(b.row, b.col);
    _vis[pa.id]?.moveTo(cb.dx, cb.dy, duration: 0.14);
    _vis[pb.id]?.moveTo(ca.dx, ca.dy, duration: 0.14);
    await Future<void>.delayed(const Duration(milliseconds: 145));

    if (!engine.canSwap(a, b, freeGlove: freeGlove)) {
      HapticFeedback.lightImpact();
      _vis[pa.id]?.moveTo(ca.dx, ca.dy, duration: 0.13);
      _vis[pb.id]?.moveTo(cb.dx, cb.dy, duration: 0.13);
      await Future<void>.delayed(const Duration(milliseconds: 135));
      _isBusy = false;
      return;
    }

    if (freeGlove) {
      activeBooster = null;
      await onBoosterConsumed(BoosterType.glove);
    }

    HapticFeedback.mediumImpact();
    final wave1 = engine.performSwap(a, b, freeGlove: freeGlove);
    _emitJuice(wave1);
    onStateChanged();
    await Future<void>.delayed(const Duration(milliseconds: 165));
    await _gravityLoop(startCombo: 2);

    if (!engine.isWon && !engine.isLost && engine.findValidMove() == null) {
      _callouts.add(_Callout(x: size.x / 2, y: size.y / 2, text: 'KARIŞTIRILIYOR!'));
      await Future<void>.delayed(const Duration(milliseconds: 220));
      shuffleWithAnimation();
    }

    onStateChanged();
    _isBusy = false;
  }

  Future<void> _gravityLoop({required int startCombo}) async {
    await _animateGravity();
    int combo = startCombo;
    while (true) {
      final collected = engine.collectBottomLemonades();
      if (collected.isNotEmpty) {
        onStateChanged();
        await Future<void>.delayed(const Duration(milliseconds: 150));
        await _animateGravity();
        continue;
      }
      final wave = engine.resolveBoardMatches(comboStep: combo);
      if (!wave.hadAction) break;
      _emitJuice(wave);
      onStateChanged();
      await Future<void>.delayed(const Duration(milliseconds: 165));
      await _animateGravity();
      combo++;
    }
  }

  Future<void> _animateGravity() async {
    final steps = engine.applyGravityAndRefill();
    double maxDur = 0.14;
    for (final s in steps) {
      final dist = (s.toRow - s.fromRow).abs();
      final dur = (0.12 + dist * 0.032).clamp(0.14, 0.30);
      if (dur > maxDur) maxDur = dur;
      final start = _center(s.fromRow, s.col);
      final target = _center(s.toRow, s.col);
      final v = _vis[s.piece.id] ??
          (_vis[s.piece.id] = _PieceVis(x: start.dx, y: start.dy)..scale = 1.0);
      v.moveTo(target.dx, target.dy, duration: dur, bounce: true);
    }
    await Future<void>.delayed(
      Duration(milliseconds: (maxDur * 1000).round() + 30),
    );
  }

  void _emitJuice(StepResolution res) {
    for (final entry in res.clearedPieces.entries) {
      _vis.remove(entry.value.id);
      final ctr = _center(entry.key.row, entry.key.col);
      if (entry.value.isObstacle) {
        _shake(4, 0.15);
        for (int i = 0; i < 7; i++) {
          final a = _rng.nextDouble() * pi * 2;
          final sp = 55 + _rng.nextDouble() * 90;
          _splinters.add(
            _WoodSplinter(
              x: ctr.dx,
              y: ctr.dy,
              vx: cos(a) * sp,
              vy: sin(a) * sp - 40,
              rot: _rng.nextDouble() * pi * 2,
              vr: (_rng.nextDouble() - 0.5) * 14,
            ),
          );
        }
      } else {
        final col = _colorOf(entry.value.type);
        _rings.add(_ShockRing(x: ctr.dx, y: ctr.dy, maxR: _cell * 0.9, color: col));
        for (int i = 0; i < 10; i++) {
          final a = (i / 10) * pi * 2 + _rng.nextDouble() * 0.4;
          final sp = 50 + _rng.nextDouble() * 110;
          _sparks.add(
            _Spark(
              x: ctr.dx,
              y: ctr.dy,
              vx: cos(a) * sp,
              vy: sin(a) * sp - 20,
              color: i % 3 == 0 ? const Color(0xFFFEF08A) : col,
              radius: 2.4 + _rng.nextDouble() * 2.6,
            ),
          );
        }
        if (entry.value.isPowerUp) {
          _shake(8, 0.28);
          _rings.add(
            _ShockRing(
              x: ctr.dx,
              y: ctr.dy,
              maxR: _cell * 2.6,
              color: const Color(0xFFFDE047),
            ),
          );
        }
      }
    }

    for (final entry in res.spawnedPowerUps.entries) {
      final ctr = _center(entry.key.row, entry.key.col);
      _vis[entry.value.id] = _PieceVis(x: ctr.dx, y: ctr.dy);
      _rings.add(
        _ShockRing(
          x: ctr.dx,
          y: ctr.dy,
          maxR: _cell * 1.4,
          color: const Color(0xFFFEF08A),
        ),
      );
    }

    if (res.comboStep >= 2) {
      HapticFeedback.heavyImpact();
      final label = res.comboStep == 2
          ? 'HARİKA!'
          : (res.comboStep == 3 ? 'MÜKEMMEL!' : 'İNANILMAZ!');
      _callouts.add(_Callout(x: size.x / 2, y: size.y * 0.46, text: label));
    }
    if (res.rainbowSpawnedAt != null) {
      _callouts.add(_Callout(x: size.x / 2, y: size.y * 0.34, text: 'GÖKKUŞAĞI HAZIR!'));
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _clock += dt;
    if (_shakeTime > 0) _shakeTime = max(0, _shakeTime - dt);

    for (final v in _vis.values) {
      if (v.t < 1.0) {
        v.t = (v.t + dt / v.dur).clamp(0.0, 1.0);
        final ease = Curves.easeOutCubic.transform(v.t);
        v.x = v.sx + (v.tx - v.sx) * ease;
        v.y = v.sy + (v.ty - v.sy) * ease;
      } else if (v.squish > 0) {
        v.squish = max(0.0, v.squish - dt * 4.5);
      }
      if (v.scale < 1.0) v.scale = (v.scale + dt * 5.8).clamp(0.0, 1.0);
    }

    for (int i = _sparks.length - 1; i >= 0; i--) {
      final s = _sparks[i];
      s.t += dt;
      if (s.t >= _Spark.dur) {
        _sparks.removeAt(i);
        continue;
      }
      s.x += s.vx * dt;
      s.y += s.vy * dt;
      s.vy += 120 * dt;
    }

    for (int i = _rings.length - 1; i >= 0; i--) {
      _rings[i].t += dt;
      if (_rings[i].t >= _ShockRing.dur) _rings.removeAt(i);
    }

    for (int i = _splinters.length - 1; i >= 0; i--) {
      final sp = _splinters[i];
      sp.t += dt;
      if (sp.t >= _WoodSplinter.dur) {
        _splinters.removeAt(i);
        continue;
      }
      sp.x += sp.vx * dt;
      sp.y += sp.vy * dt;
      sp.vy += 220 * dt;
      sp.rot += sp.vr * dt;
    }

    for (int i = _callouts.length - 1; i >= 0; i--) {
      _callouts[i].t += dt;
      _callouts[i].y -= 28 * dt;
      if (_callouts[i].t >= _Callout.dur) _callouts.removeAt(i);
    }
  }

  @override
  void render(Canvas canvas) {
    canvas.save();
    if (_shakeTime > 0) {
      final m = _shakeMag * (_shakeTime / 0.25);
      canvas.translate((_rng.nextDouble() - 0.5) * m, (_rng.nextDouble() - 0.5) * m);
    }

    // Light stone garden edging directly on the sunlit lawn (Gardenscapes look)
    final edgePaint = Paint()..color = const Color(0xFFB9A37C);
    for (int r = 0; r < engine.rows; r++) {
      for (int c = 0; c < engine.cols; c++) {
        if (!engine.isActiveCell(r, c)) continue;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(c * _cell - 1.5, r * _cell - 1.5, _cell + 3, _cell + 3),
            const Radius.circular(8),
          ),
          edgePaint,
        );
      }
    }

    // Cream stone tiles & lush gnome-hiding grass tiles
    for (int r = 0; r < engine.rows; r++) {
      for (int c = 0; c < engine.cols; c++) {
        if (!engine.isActiveCell(r, c)) continue;
        final rect = Rect.fromLTWH(c * _cell + 1.5, r * _cell + 1.5, _cell - 3, _cell - 3);
        final covered = engine.hasGnomeCover(r, c);
        final fill = covered
            ? ((r + c).isEven ? const Color(0xFF57C84D) : const Color(0xFF43B33A))
            : ((r + c).isEven ? const Color(0xFFF7EEDB) : const Color(0xFFE9DCBE));
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(7)),
          Paint()..color = fill,
        );
        if (covered && engine.hasHiddenGnome(r, c)) {
          final ctr = _center(r, c);
          final hat = Path()
            ..moveTo(ctr.dx, ctr.dy - 9)
            ..lineTo(ctr.dx + 8, ctr.dy + 4)
            ..lineTo(ctr.dx - 8, ctr.dy + 4)
            ..close();
          canvas.drawPath(hat, Paint()..color = const Color(0xAAEF4444));
        }
      }
    }

    // Pieces + Ice overlay
    for (int r = 0; r < engine.rows; r++) {
      for (int c = 0; c < engine.cols; c++) {
        final p = engine.pieceAt(r, c);
        if (p == null) continue;
        final v = _vis[p.id];
        if (v == null) continue;
        _drawPiece(canvas, p, v, _selected == GridPos(r, c), engine.hasIce(r, c));
      }
    }

    // Shockwave rings
    for (final rg in _rings) {
      final p = Curves.easeOutCubic.transform((rg.t / _ShockRing.dur).clamp(0.0, 1.0));
      canvas.drawCircle(
        Offset(rg.x, rg.y),
        rg.maxR * p,
        Paint()
          ..color = rg.color.withValues(alpha: (1 - p).clamp(0.0, 1.0))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4 * (1 - p * 0.6),
      );
    }

    // Wood splinters
    for (final sp in _splinters) {
      final a = (1 - sp.t / _WoodSplinter.dur).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(sp.x, sp.y);
      canvas.rotate(sp.rot);
      canvas.drawRect(
        const Rect.fromLTWH(-5, -2.5, 10, 5),
        Paint()..color = const Color(0xFFD97706).withValues(alpha: a),
      );
      canvas.restore();
    }

    // Sparks
    for (final s in _sparks) {
      final a = (1 - s.t / _Spark.dur).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(s.x, s.y),
        s.radius * (0.5 + a * 0.5),
        Paint()..color = s.color.withValues(alpha: a),
      );
    }

    // Callouts
    for (final co in _callouts) {
      final p = (co.t / _Callout.dur).clamp(0.0, 1.0);
      final a = p < 0.55 ? 1.0 : (1.0 - (p - 0.55) / 0.45).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: co.text,
          style: TextStyle(
            color: const Color(0xFFFFE866).withValues(alpha: a),
            fontSize: 22,
            fontWeight: FontWeight.w900,
            shadows: [
              Shadow(color: const Color(0xFF6B2F00).withValues(alpha: a), blurRadius: 5),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(co.x - tp.width / 2, co.y - tp.height / 2));
    }

    if (frozen) {
      final iceRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: _cell * 0.88, height: _cell * 0.88),
        const Radius.circular(7),
      );
      canvas.drawRRect(iceRect, Paint()..color = const Color(0x85BAE6FD));
      canvas.drawRRect(
        iceRect,
        Paint()
          ..color = const Color(0xFFE0F2FE)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    canvas.restore();
  }

  Color _colorOf(PieceType t) => switch (t) {
        PieceType.apple => const Color(0xFFEF4444),
        PieceType.pear => const Color(0xFFFACC15),
        PieceType.drop => const Color(0xFF38BDF8),
        PieceType.flower => const Color(0xFFF472B6),
        PieceType.leaf => const Color(0xFF22C55E),
        PieceType.crate => const Color(0xFFD97706),
        PieceType.lemonade => const Color(0xFFFDE047),
      };

  void _drawPiece(
    Canvas canvas,
    GardenPiece piece,
    _PieceVis v,
    bool selected,
    bool frozen,
  ) {
    final r = _cell * 0.37 * v.scale;
    canvas.save();
    canvas.translate(v.x, v.y);

    if (v.squish > 0.01 && v.t >= 1.0) {
      final b = sin(v.squish * pi * 2) * 0.12 * v.squish;
      canvas.scale(1 + b, 1 - b);
    }
    if (selected) {
      final s = 1.13 + sin(_clock * 10) * 0.04;
      canvas.scale(s);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: _cell * 0.86, height: _cell * 0.86),
          const Radius.circular(10),
        ),
        Paint()
          ..color = const Color(0xFFFEF08A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
    }

    // Contact shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, r * 0.8), width: r * 1.4, height: r * 0.45),
      Paint()..color = const Color(0xFF341806).withValues(alpha: 0.24),
    );

    if (piece.powerUp == PowerUpType.rainbowBlast) {
      canvas.rotate(_clock * 2.5);
      canvas.drawCircle(
        Offset.zero,
        r * 1.04,
        Paint()
          ..shader = const SweepGradient(
            colors: [
              Color(0xFFEF4444),
              Color(0xFFFACC15),
              Color(0xFF22C55E),
              Color(0xFF38BDF8),
              Color(0xFFA855F7),
              Color(0xFFEF4444),
            ],
          ).createShader(Rect.fromCircle(center: Offset.zero, radius: r * 1.05)),
      );
      canvas.drawCircle(Offset.zero, r * 0.44, Paint()..color = Colors.white);
      canvas.restore();
      return;
    }

    if (piece.powerUp == PowerUpType.firecracker) {
      canvas.rotate(-0.35);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: r * 0.95, height: r * 1.72),
          const Radius.circular(6),
        ),
        Paint()..color = const Color(0xFFEF4444),
      );
      canvas.drawRect(
        Rect.fromCenter(center: const Offset(0, -2), width: r * 0.92, height: r * 0.3),
        Paint()..color = const Color(0xFFFDE047),
      );
      canvas.drawCircle(Offset(4, -r * 1.08), 3.6, Paint()..color = const Color(0xFFFEF9C3));
      canvas.restore();
      return;
    }

    if (piece.powerUp == PowerUpType.dynamite) {
      canvas.rotate(-0.2);
      for (final dx in [-5.0, 0.0, 5.0]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(dx, 0), width: 7, height: r * 1.75),
            const Radius.circular(3),
          ),
          Paint()..color = const Color(0xFFDC2626),
        );
      }
      canvas.drawRect(
        const Rect.fromLTWH(-10, -3, 20, 6),
        Paint()..color = const Color(0xFFFEF3C7),
      );
      canvas.drawCircle(Offset(2, -r * 1.12), 4.4, Paint()..color = const Color(0xFFFEF9C3));
      canvas.restore();
      return;
    }

    if (piece.powerUp == PowerUpType.bomb) {
      canvas.drawCircle(
        const Offset(0, 2),
        r * 0.92,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.35),
            colors: const [Color(0xFF64748B), Color(0xFF1E293B), Color(0xFF020617)],
          ).createShader(Rect.fromCircle(center: const Offset(0, 2), radius: r)),
      );
      canvas.drawCircle(Offset(r * 0.36, -r * 0.84), 4.2, Paint()..color = const Color(0xFFF97316));
      canvas.restore();
      return;
    }

    switch (piece.type) {
      case PieceType.crate:
        final outer = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: r * 1.96, height: r * 1.96),
          const Radius.circular(6),
        );
        canvas.drawRRect(
          outer,
          Paint()
            ..shader = LinearGradient(
              colors: piece.crateHp >= 2
                  ? const [Color(0xFFD97706), Color(0xFF78350F)]
                  : const [Color(0xFFF59E0B), Color(0xFFB45309)],
            ).createShader(outer.outerRect),
        );
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: r * 1.44, height: r * 1.44),
          Paint()
            ..color = piece.crateHp >= 2 ? const Color(0xFF92400E) : const Color(0xFFC26D1F),
        );
        final brace = Paint()
          ..color = const Color(0xFF5A2A08)
          ..strokeWidth = piece.crateHp >= 2 ? 3.2 : 2.2;
        canvas.drawLine(Offset(-r * 0.7, -r * 0.7), Offset(r * 0.7, r * 0.7), brace);
        canvas.drawLine(Offset(r * 0.7, -r * 0.7), Offset(-r * 0.7, r * 0.7), brace);
        final nail = Paint()..color = const Color(0xFFFEF3C7);
        for (final pt in [
          Offset(-r * 0.82, -r * 0.82),
          Offset(r * 0.82, -r * 0.82),
          Offset(-r * 0.82, r * 0.82),
          Offset(r * 0.82, r * 0.82),
        ]) {
          canvas.drawCircle(pt, 1.8, nail);
        }
      case PieceType.apple:
        final p = Path()
          ..moveTo(0, -r * 0.56)
          ..cubicTo(r * 0.55, -r * 1.05, r * 1.15, -r * 0.15, r * 0.72, r * 0.65)
          ..cubicTo(r * 0.42, r * 1.02, r * 0.1, r * 0.88, 0, r * 0.74)
          ..cubicTo(-r * 0.1, r * 0.88, -r * 0.42, r * 1.02, -r * 0.72, r * 0.65)
          ..cubicTo(-r * 1.15, -r * 0.15, -r * 0.55, -r * 1.05, 0, -r * 0.56);
        canvas.drawPath(
          p,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-0.3, -0.3),
              colors: [Color(0xFFFF8A8A), Color(0xFFEF4444), Color(0xFFB91C1C)],
            ).createShader(Rect.fromCircle(center: Offset.zero, radius: r * 1.05)),
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(-r * 0.34, -r * 0.2), width: r * 0.28, height: r * 0.48),
          Paint()..color = Colors.white.withValues(alpha: 0.55),
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(r * 0.3, -r * 0.74), width: r * 0.56, height: r * 0.28),
          Paint()..color = const Color(0xFF22C55E),
        );
      case PieceType.pear:
        final p = Path()
          ..moveTo(0, -r * 0.88)
          ..cubicTo(r * 0.42, -r * 0.86, r * 0.46, -r * 0.25, r * 0.76, r * 0.25)
          ..cubicTo(r * 0.92, r * 0.75, r * 0.42, r * 0.96, 0, r * 0.92)
          ..cubicTo(-r * 0.42, r * 0.96, -r * 0.92, r * 0.75, -r * 0.76, r * 0.25)
          ..cubicTo(-r * 0.46, -r * 0.25, -r * 0.42, -r * 0.86, 0, -r * 0.88);
        canvas.drawPath(
          p,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-0.25, -0.15),
              colors: [Color(0xFFFEF9C3), Color(0xFFFACC15), Color(0xFFCA8A04)],
            ).createShader(Rect.fromCircle(center: Offset.zero, radius: r * 1.05)),
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(-r * 0.24, r * 0.18), width: r * 0.24, height: r * 0.46),
          Paint()..color = Colors.white.withValues(alpha: 0.55),
        );
      case PieceType.drop:
        final p = Path()
          ..moveTo(0, -r * 0.98)
          ..cubicTo(r * 0.6, -r * 0.25, r * 0.95, r * 0.45, 0, r * 0.92)
          ..cubicTo(-r * 0.95, r * 0.45, -r * 0.6, -r * 0.25, 0, -r * 0.98);
        canvas.drawPath(
          p,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-0.25, 0.05),
              colors: [Color(0xFFE0F2FE), Color(0xFF38BDF8), Color(0xFF0284C7)],
            ).createShader(Rect.fromCircle(center: Offset.zero, radius: r * 1.05)),
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(-r * 0.22, r * 0.18), width: r * 0.24, height: r * 0.46),
          Paint()..color = Colors.white.withValues(alpha: 0.7),
        );
      case PieceType.flower:
        for (int i = 0; i < 5; i++) {
          final a = (2 * pi / 5) * i - pi / 2;
          final c = Offset(cos(a) * r * 0.5, sin(a) * r * 0.5);
          canvas.drawCircle(
            c,
            r * 0.42,
            Paint()
              ..shader = RadialGradient(
                colors: const [Color(0xFFFCE7F3), Color(0xFFF472B6), Color(0xFFBE185D)],
              ).createShader(Rect.fromCircle(center: c, radius: r * 0.44)),
          );
        }
        canvas.drawCircle(
          Offset.zero,
          r * 0.36,
          Paint()
            ..shader = const RadialGradient(
              colors: [Color(0xFFFEF9C3), Color(0xFFFACC15), Color(0xFFB45309)],
            ).createShader(Rect.fromCircle(center: Offset.zero, radius: r * 0.38)),
        );
      case PieceType.lemonade:
        canvas.drawLine(
          Offset(4, -r * 0.2),
          Offset(r * 0.52, -r * 1.05),
          Paint()
            ..color = const Color(0xFFEF4444)
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round,
        );
        final cup = Path()
          ..moveTo(-r * 0.62, -r * 0.55)
          ..lineTo(r * 0.62, -r * 0.55)
          ..lineTo(r * 0.44, r * 0.85)
          ..lineTo(-r * 0.44, r * 0.85)
          ..close();
        canvas.drawPath(cup, Paint()..color = const Color(0xFFFEF08A));
        canvas.drawPath(
          cup,
          Paint()
            ..color = const Color(0xFF0284C7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      case PieceType.leaf:
        final p = Path()
          ..moveTo(-r * 0.78, r * 0.64)
          ..cubicTo(-r * 0.85, -r * 0.55, r * 0.15, -r * 0.95, r * 0.86, -r * 0.72)
          ..cubicTo(r * 0.82, r * 0.25, r * 0.15, r * 0.92, -r * 0.78, r * 0.64);
        canvas.drawPath(
          p,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-0.2, -0.2),
              colors: [Color(0xFF86EFAC), Color(0xFF22C55E), Color(0xFF15803D)],
            ).createShader(Rect.fromCircle(center: Offset.zero, radius: r * 1.1)),
        );
        canvas.drawLine(
          Offset(-r * 0.56, r * 0.46),
          Offset(r * 0.52, -r * 0.46),
          Paint()
            ..color = const Color(0xFFDCFCE7)
            ..strokeWidth = 1.8
            ..strokeCap = StrokeCap.round,
        );
    }

    if (frozen) {
      final iceRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: _cell * 0.88, height: _cell * 0.88),
        const Radius.circular(7),
      );
      canvas.drawRRect(iceRect, Paint()..color = const Color(0x85BAE6FD));
      canvas.drawRRect(
        iceRect,
        Paint()
          ..color = const Color(0xFFE0F2FE)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    canvas.restore();
  }
}
