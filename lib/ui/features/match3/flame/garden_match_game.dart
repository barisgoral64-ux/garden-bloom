import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/logic/garden_match_engine.dart';
import '../../../../domain/models/garden_models.dart';

/// FlameGame hosting the Gardenscapes-style Match-3 board.
class GardenMatchGame extends FlameGame {
  GardenMatchGame({
    required this.engine,
    required this.onStateChanged,
    required this.onShovelConsumed,
  });

  final GardenMatchEngine engine;
  final VoidCallback onStateChanged;
  final Future<void> Function() onShovelConsumed;

  late final GardenBoardComponent board;

  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    board = GardenBoardComponent(
      engine: engine,
      onStateChanged: onStateChanged,
      onShovelConsumed: onShovelConsumed,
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
    final side = min(viewport.x - 16, viewport.y - 16).clamp(240.0, 520.0);
    board.resizeBoard(side, Vector2(viewport.x / 2, viewport.y / 2));
  }

  void setShovelArmed(bool armed) {
    if (isLoaded) board.shovelArmed = armed;
  }

  void refreshAfterExtraMoves() {
    onStateChanged();
  }
}

class _BurstParticle {
  _BurstParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.color,
  });
  double x;
  double y;
  double vx;
  double vy;
  final Color color;
  double elapsed = 0;
  static const double duration = 0.45;
}

class _FloatingCallout {
  _FloatingCallout({required this.x, required this.y, required this.text});
  final double x;
  double y;
  final String text;
  double elapsed = 0;
  static const double duration = 0.8;
}

class _PieceVisual {
  _PieceVisual({required this.x, required this.y})
      : sx = x,
        sy = y,
        tx = x,
        ty = y;

  double x;
  double y;
  double sx;
  double sy;
  double tx;
  double ty;
  double t = 1.0;
  double dur = 0.14;
  double scale = 0.4;

  void moveTo(double nx, double ny, {double duration = 0.14}) {
    sx = x;
    sy = y;
    tx = nx;
    ty = ny;
    t = 0.0;
    dur = duration;
  }
}

class GardenBoardComponent extends PositionComponent
    with TapCallbacks, DragCallbacks {
  GardenBoardComponent({
    required this.engine,
    required this.onStateChanged,
    required this.onShovelConsumed,
  }) : super(anchor: Anchor.center);

  final GardenMatchEngine engine;
  final VoidCallback onStateChanged;
  final Future<void> Function() onShovelConsumed;

  final Map<int, _PieceVisual> _visuals = {};
  final List<_BurstParticle> _particles = [];
  final List<_FloatingCallout> _callouts = [];

  double _cell = 46.0;
  double _clock = 0.0;
  bool _isBusy = false;
  bool shovelArmed = false;

  GridPos? _selected;
  GridPos? _dragStartCell;
  Vector2? _dragOrigin;
  bool _dragSwapped = false;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _syncVisualsSnap();
  }

  void resizeBoard(double side, Vector2 center) {
    size = Vector2.all(side);
    position = center;
    _cell = side / max(engine.rows, engine.cols);
    _syncVisualsSnap();
  }

  Offset _cellCenter(int r, int c) =>
      Offset((c + 0.5) * _cell, (r + 0.5) * _cell);

  void _syncVisualsSnap() {
    _visuals.clear();
    for (int r = 0; r < engine.rows; r++) {
      for (int c = 0; c < engine.cols; c++) {
        final p = engine.pieceAt(r, c);
        if (p == null) continue;
        final ctr = _cellCenter(r, c);
        _visuals[p.id] = _PieceVisual(x: ctr.dx, y: ctr.dy)..scale = 1.0;
      }
    }
  }

  GridPos? _localToCell(Vector2 local) {
    final c = (local.x / _cell).floor();
    final r = (local.y / _cell).floor();
    if (!engine.isActiveCell(r, c)) return null;
    return GridPos(r, c);
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (_isBusy || engine.isWon || engine.isLost) return;
    final hit = _localToCell(event.localPosition);
    if (hit == null) return;

    if (shovelArmed) {
      _runShovel(hit);
      return;
    }

    final piece = engine.pieceAtPos(hit);
    if (piece == null || piece.isObstacle) return;

    if (_selected == null) {
      _selected = hit;
      HapticFeedback.selectionClick();
    } else if (_selected == hit) {
      _selected = null;
    } else if (_selected!.isAdjacentTo(hit)) {
      final first = _selected!;
      _selected = null;
      _runSwap(first, hit);
    } else {
      _selected = hit;
      HapticFeedback.selectionClick();
    }
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (_isBusy || shovelArmed || engine.isWon || engine.isLost) return;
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
    _runSwap(_dragStartCell!, GridPos(nr, nc));
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _dragStartCell = null;
    _dragOrigin = null;
    _dragSwapped = false;
  }

  Future<void> _runShovel(GridPos pos) async {
    _isBusy = true;
    shovelArmed = false;
    await onShovelConsumed();
    HapticFeedback.mediumImpact();

    final res = engine.useShovel(pos);
    _spawnEffects(res);
    onStateChanged();
    await Future<void>.delayed(const Duration(milliseconds: 160));
    await _runGravityAndCascades(startCombo: 2);
    _isBusy = false;
  }

  Future<void> _runSwap(GridPos a, GridPos b) async {
    final pa = engine.pieceAtPos(a);
    final pb = engine.pieceAtPos(b);
    if (pa == null || pb == null || pa.isObstacle || pb.isObstacle) return;

    _isBusy = true;
    final ca = _cellCenter(a.row, a.col);
    final cb = _cellCenter(b.row, b.col);
    _visuals[pa.id]?.moveTo(cb.dx, cb.dy, duration: 0.14);
    _visuals[pb.id]?.moveTo(ca.dx, ca.dy, duration: 0.14);
    await Future<void>.delayed(const Duration(milliseconds: 150));

    if (!engine.canSwap(a, b)) {
      HapticFeedback.lightImpact();
      _visuals[pa.id]?.moveTo(ca.dx, ca.dy, duration: 0.13);
      _visuals[pb.id]?.moveTo(cb.dx, cb.dy, duration: 0.13);
      await Future<void>.delayed(const Duration(milliseconds: 140));
      _isBusy = false;
      return;
    }

    HapticFeedback.mediumImpact();
    final firstWave = engine.performSwap(a, b);
    _spawnEffects(firstWave);
    onStateChanged();
    await Future<void>.delayed(const Duration(milliseconds: 170));

    await _runGravityAndCascades(startCombo: 2);

    if (!engine.isWon && !engine.isLost && engine.findValidMove() == null) {
      _callouts.add(
        _FloatingCallout(x: size.x / 2, y: size.y / 2, text: 'KARIŞTIRILIYOR!'),
      );
      await Future<void>.delayed(const Duration(milliseconds: 220));
      engine.shuffleMovablePieces();
      _syncVisualsSnap();
    }

    onStateChanged();
    _isBusy = false;
  }

  Future<void> _runGravityAndCascades({required int startCombo}) async {
    await _animateGravity();
    int combo = startCombo;
    while (true) {
      final wave = engine.resolveBoardMatches(comboStep: combo);
      if (!wave.hadAction) break;
      _spawnEffects(wave);
      onStateChanged();
      await Future<void>.delayed(const Duration(milliseconds: 170));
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
      final start = _cellCenter(s.fromRow, s.col);
      final target = _cellCenter(s.toRow, s.col);
      final vis = _visuals[s.piece.id] ??
          (_visuals[s.piece.id] = _PieceVisual(x: start.dx, y: start.dy)
            ..scale = 1.0);
      vis.moveTo(target.dx, target.dy, duration: dur);
    }
    await Future<void>.delayed(
      Duration(milliseconds: (maxDur * 1000).round() + 30),
    );
  }

  void _spawnEffects(StepResolution res) {
    final rng = Random();
    for (final entry in res.clearedPieces.entries) {
      _visuals.remove(entry.value.id);
      final ctr = _cellCenter(entry.key.row, entry.key.col);
      final color = _colorForPiece(entry.value.type);
      for (int i = 0; i < 8; i++) {
        final a = rng.nextDouble() * pi * 2;
        final sp = 45 + rng.nextDouble() * 95;
        _particles.add(
          _BurstParticle(
            x: ctr.dx,
            y: ctr.dy,
            vx: cos(a) * sp,
            vy: sin(a) * sp,
            color: color,
          ),
        );
      }
    }
    for (final entry in res.spawnedPowerUps.entries) {
      final ctr = _cellCenter(entry.key.row, entry.key.col);
      _visuals[entry.value.id] = _PieceVisual(x: ctr.dx, y: ctr.dy);
    }
    if (res.comboStep >= 2) {
      HapticFeedback.heavyImpact();
      _callouts.add(
        _FloatingCallout(
          x: size.x / 2,
          y: size.y * 0.45,
          text: 'HARİKA! x${res.comboStep}',
        ),
      );
    }
    if (res.rainbowSpawnedAt != null) {
      _callouts.add(
        _FloatingCallout(
          x: size.x / 2,
          y: size.y * 0.35,
          text: 'GÖKKUŞAĞI HAZIR!',
        ),
      );
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _clock += dt;

    for (final vis in _visuals.values) {
      if (vis.t < 1.0) {
        vis.t = (vis.t + dt / vis.dur).clamp(0.0, 1.0);
        final ease = Curves.easeOutCubic.transform(vis.t);
        vis.x = vis.sx + (vis.tx - vis.sx) * ease;
        vis.y = vis.sy + (vis.ty - vis.sy) * ease;
      }
      if (vis.scale < 1.0) {
        vis.scale = (vis.scale + dt * 5.5).clamp(0.0, 1.0);
      }
    }

    for (int i = _particles.length - 1; i >= 0; i--) {
      final p = _particles[i];
      p.elapsed += dt;
      if (p.elapsed >= _BurstParticle.duration) {
        _particles.removeAt(i);
        continue;
      }
      p.x += p.vx * dt;
      p.y += p.vy * dt;
    }

    for (int i = _callouts.length - 1; i >= 0; i--) {
      final c = _callouts[i];
      c.elapsed += dt;
      c.y -= 40 * dt;
      if (c.elapsed >= _FloatingCallout.duration) {
        _callouts.removeAt(i);
      }
    }
  }

  @override
  void render(Canvas canvas) {
    // Warm wooden board frame
    final framePaint = Paint()..color = const Color(0xFF5A3519);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-6, -6, size.x + 12, size.y + 12),
        const Radius.circular(18),
      ),
      framePaint,
    );

    // Draw active cells + grass overlay
    for (int r = 0; r < engine.rows; r++) {
      for (int c = 0; c < engine.cols; c++) {
        if (!engine.isActiveCell(r, c)) continue;
        final rect = Rect.fromLTWH(
          c * _cell + 2,
          r * _cell + 2,
          _cell - 4,
          _cell - 4,
        );
        final isGrass = engine.hasGrass(r, c);
        final cellColor = isGrass
            ? ((r + c).isEven ? const Color(0xFF6EE787) : const Color(0xFF4ADE80))
            : ((r + c).isEven ? const Color(0xFFF6E7CC) : const Color(0xFFEAD4AE));
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(9)),
          Paint()..color = cellColor,
        );
      }
    }

    // Draw pieces
    for (int r = 0; r < engine.rows; r++) {
      for (int c = 0; c < engine.cols; c++) {
        final piece = engine.pieceAt(r, c);
        if (piece == null) continue;
        final vis = _visuals[piece.id];
        if (vis == null) continue;
        final isSel = _selected == GridPos(r, c);
        _drawPiece(canvas, piece, Offset(vis.x, vis.y), _cell * 0.34 * vis.scale, isSel);
      }
    }

    // Particles
    for (final p in _particles) {
      final a = (1.0 - p.elapsed / _BurstParticle.duration).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(p.x, p.y),
        3.5,
        Paint()..color = p.color.withValues(alpha: a),
      );
    }

    // Callouts
    for (final c in _callouts) {
      final a = (1.0 - c.elapsed / _FloatingCallout.duration).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: c.text,
          style: TextStyle(
            color: const Color(0xFFFDE047).withValues(alpha: a),
            fontSize: 20,
            fontWeight: FontWeight.w900,
            shadows: [
              Shadow(
                color: const Color(0xFF5A3519).withValues(alpha: a),
                blurRadius: 6,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(c.x - tp.width / 2, c.y - tp.height / 2));
    }
  }

  Color _colorForPiece(PieceType type) {
    return switch (type) {
      PieceType.apple => const Color(0xFFEF4444),
      PieceType.pear => const Color(0xFFFACC15),
      PieceType.drop => const Color(0xFF38BDF8),
      PieceType.flower => const Color(0xFFF472B6),
      PieceType.leaf => const Color(0xFF22C55E),
      PieceType.crate => const Color(0xFFD97706),
    };
  }

  void _drawPiece(
    Canvas canvas,
    GardenPiece piece,
    Offset center,
    double r,
    bool selected,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (selected) {
      final s = 1.12 + sin(_clock * 10) * 0.04;
      canvas.scale(s);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: _cell * 0.84, height: _cell * 0.84),
          const Radius.circular(10),
        ),
        Paint()
          ..color = const Color(0xFFFDE047)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
    }

    if (piece.powerUp == PowerUpType.rainbowBlast) {
      canvas.rotate(_clock * 2.4);
      final sweep = Paint()
        ..shader = const SweepGradient(
          colors: [
            Color(0xFFEF4444),
            Color(0xFFFACC15),
            Color(0xFF22C55E),
            Color(0xFF38BDF8),
            Color(0xFFA855F7),
            Color(0xFFEF4444),
          ],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: r * 1.1));
      canvas.drawCircle(Offset.zero, r * 1.02, sweep);
      canvas.drawCircle(Offset.zero, r * 0.45, Paint()..color = Colors.white);
      canvas.restore();
      return;
    }

    if (piece.powerUp == PowerUpType.firecracker) {
      canvas.rotate(-0.35);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: r * 0.95, height: r * 1.75),
          const Radius.circular(6),
        ),
        Paint()..color = const Color(0xFFEF4444),
      );
      canvas.drawRect(
        Rect.fromCenter(center: const Offset(0, -2), width: r * 0.95, height: r * 0.34),
        Paint()..color = const Color(0xFFFDE047),
      );
      canvas.drawCircle(
        Offset(4, -r * 1.08),
        3.5,
        Paint()..color = const Color(0xFFFEF08A),
      );
      canvas.restore();
      return;
    }

    if (piece.powerUp == PowerUpType.bomb) {
      canvas.drawCircle(const Offset(0, 2), r * 0.92, Paint()..color = const Color(0xFF1E293B));
      canvas.drawCircle(
        Offset(-r * 0.28, -r * 0.2),
        r * 0.26,
        Paint()..color = Colors.white.withValues(alpha: 0.3),
      );
      canvas.drawCircle(
        Offset(r * 0.36, -r * 0.85),
        4.2,
        Paint()..color = const Color(0xFFF97316),
      );
      canvas.restore();
      return;
    }

    switch (piece.type) {
      case PieceType.crate:
        final outer = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: r * 1.95, height: r * 1.95),
          const Radius.circular(7),
        );
        canvas.drawRRect(outer, Paint()..color = const Color(0xFF92400E));
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: r * 1.55, height: r * 1.55),
          Paint()
            ..color = piece.crateHp >= 2
                ? const Color(0xFFB45309)
                : const Color(0xFFD97706),
        );
        final brace = Paint()
          ..color = const Color(0xFF451A03)
          ..strokeWidth = piece.crateHp >= 2 ? 3.2 : 2.0;
        canvas.drawLine(Offset(-r * 0.72, -r * 0.72), Offset(r * 0.72, r * 0.72), brace);
        canvas.drawLine(Offset(r * 0.72, -r * 0.72), Offset(-r * 0.72, r * 0.72), brace);
      case PieceType.apple:
        final red = Paint()..color = const Color(0xFFEF4444);
        canvas.drawCircle(Offset(-r * 0.26, 2), r * 0.66, red);
        canvas.drawCircle(Offset(r * 0.26, 2), r * 0.66, red);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(-r * 0.32, -r * 0.14), width: r * 0.28, height: r * 0.45),
          Paint()..color = Colors.white.withValues(alpha: 0.42),
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(r * 0.28, -r * 0.7), width: r * 0.55, height: r * 0.28),
          Paint()..color = const Color(0xFF22C55E),
        );
      case PieceType.pear:
        final yellow = Paint()..color = const Color(0xFFFACC15);
        canvas.drawCircle(Offset(0, r * 0.24), r * 0.68, yellow);
        canvas.drawCircle(Offset(0, -r * 0.32), r * 0.44, yellow);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(-r * 0.24, r * 0.15), width: r * 0.24, height: r * 0.44),
          Paint()..color = Colors.white.withValues(alpha: 0.45),
        );
      case PieceType.drop:
        final path = Path()
          ..moveTo(0, -r * 0.95)
          ..quadraticBezierTo(r * 0.9, r * 0.15, 0, r * 0.9)
          ..quadraticBezierTo(-r * 0.9, r * 0.15, 0, -r * 0.95);
        canvas.drawPath(path, Paint()..color = const Color(0xFF38BDF8));
        canvas.drawOval(
          Rect.fromCenter(center: Offset(-r * 0.2, r * 0.14), width: r * 0.24, height: r * 0.44),
          Paint()..color = Colors.white.withValues(alpha: 0.58),
        );
      case PieceType.flower:
        final pink = Paint()..color = const Color(0xFFF472B6);
        for (int i = 0; i < 5; i++) {
          final a = (2 * pi / 5) * i - pi / 2;
          canvas.drawCircle(Offset(cos(a) * r * 0.48, sin(a) * r * 0.48), r * 0.4, pink);
        }
        canvas.drawCircle(Offset.zero, r * 0.34, Paint()..color = const Color(0xFFFDE047));
      case PieceType.leaf:
        final path = Path()
          ..moveTo(-r * 0.76, r * 0.6)
          ..quadraticBezierTo(-r * 0.62, -r * 0.85, r * 0.8, -r * 0.7)
          ..quadraticBezierTo(r * 0.62, r * 0.82, -r * 0.76, r * 0.6);
        canvas.drawPath(path, Paint()..color = const Color(0xFF22C55E));
        canvas.drawLine(
          Offset(-r * 0.52, r * 0.44),
          Offset(r * 0.48, -r * 0.44),
          Paint()
            ..color = const Color(0xFFBBF7D0)
            ..strokeWidth = 1.8,
        );
    }
    canvas.restore();
  }
}
