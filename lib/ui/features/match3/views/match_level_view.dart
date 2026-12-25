import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../../../../domain/logic/garden_match_engine.dart';
import '../../../../domain/logic/level_catalog.dart';
import '../../../../domain/models/garden_models.dart';
import '../../../core/garden_theme.dart';
import '../../garden/view_models/garden_app_view_model.dart';
import '../flame/garden_match_game.dart';

/// Gardenscapes reference-matched Match-3 screen: sunlit green lawn backdrop,
/// left vertical wooden plaque (Butler portrait + vertical goals + moves + Rainbow Orb),
/// center stone-edged board, right vertical circular boosters, and AdMob modals.
class MatchLevelView extends StatefulWidget {
  const MatchLevelView({
    super.key,
    required this.appViewModel,
    required this.levelNumber,
  });

  final GardenAppViewModel appViewModel;
  final int levelNumber;

  @override
  State<MatchLevelView> createState() => _MatchLevelViewState();
}

class _MatchLevelViewState extends State<MatchLevelView> {
  late GardenMatchEngine _engine;
  late GardenMatchGame _game;
  BoosterType? _activeBooster;
  int _rakesLeft = 2;
  int _glovesLeft = 2;
  bool _winHandled = false;
  int _earnedCoins = 0;
  bool _coinsDoubled = false;

  GardenAppViewModel get _vm => widget.appViewModel;

  @override
  void initState() {
    super.initState();
    final def = LevelCatalog.getLevel(widget.levelNumber);
    _engine = GardenMatchEngine(definition: def);
    _game = GardenMatchGame(
      engine: _engine,
      onStateChanged: _handleBoardChanged,
      onBoosterConsumed: (booster) async {
        if (booster == BoosterType.shovel) {
          await _vm.consumeShovel();
        } else if (booster == BoosterType.rake && _rakesLeft > 0) {
          _rakesLeft--;
        } else if (booster == BoosterType.glove && _glovesLeft > 0) {
          _glovesLeft--;
        }
        if (mounted) setState(() => _activeBooster = null);
      },
    );
  }

  Future<void> _handleBoardChanged() async {
    if (!mounted) return;
    if (_engine.isWon && !_winHandled) {
      _winHandled = true;
      final reward = await _vm.onLevelWon(leftoverMoves: _engine.movesLeft);
      if (mounted) setState(() => _earnedCoins = reward);
      return;
    }
    setState(() {});
  }

  Future<void> _watchAdForMoves() async {
    final ok = await _vm.watchAdForExtraMoves();
    if (ok && mounted) {
      _engine.addExtraMoves(5);
      _game.refreshAfterExtraMoves();
      setState(() {});
    }
  }

  Future<void> _buyMovesWithCoins() async {
    final ok = await _vm.buyExtraMovesWithCoins(cost: 90);
    if (ok && mounted) {
      _engine.addExtraMoves(5);
      _game.refreshAfterExtraMoves();
      setState(() {});
    }
  }

  Future<void> _giveUpAndExit() async {
    await _vm.consumeLifeOnLoss();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.1, -0.15),
            radius: 1.05,
            colors: [Color(0xFF86D93F), Color(0xFF5EB529), Color(0xFF3A8217)],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Row(
                children: [
                  _buildLeftWoodPanel(),
                  Expanded(child: GameWidget(game: _game)),
                  _buildRightBoosterColumn(),
                ],
              ),
              if (_engine.isWon) _buildWinOverlay(),
              if (_engine.isLost) _buildOutOfMovesOverlay(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLeftWoodPanel() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 10, 4, 10),
      child: SizedBox(
        width: 68,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF9E6230), Color(0xFF6B3C17)],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFD9A05B), width: 2.2),
                boxShadow: const [
                  BoxShadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 4)),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFFFE680), width: 2),
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/butler_portrait.jpg',
                        width: 46,
                        height: 46,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ..._engine.goals.map(_buildGoalTile),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Divider(color: Color(0x66FFE680), height: 2),
                  ),
                  const Text(
                    'HAMLE',
                    style: TextStyle(
                      color: Color(0xFFFFE680),
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                  Text(
                    '${_engine.movesLeft}',
                    style: TextStyle(
                      color: _engine.movesLeft <= 5 ? const Color(0xFFFF8A8A) : Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            // Bottom-left Rainbow Blast Glass Orb
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF2B1508),
                border: Border.all(color: const Color(0xFFF6C86E), width: 3),
                boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 8)],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  FractionallySizedBox(
                    heightFactor: _engine.rainbowCharge / 100.0,
                    widthFactor: 1.0,
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Color(0xFF38BDF8), Color(0xFFF472B6), Color(0xFFFDE047)],
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: Text(
                      '${_engine.rainbowCharge}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalTile(LevelGoal goal) {
    final dotColor = switch (goal.kind) {
      GoalKind.grass => GardenTheme.leafLight,
      GoalKind.ice => const Color(0xFF7DD3FC),
      GoalKind.gnome => const Color(0xFFEF4444),
      GoalKind.piece => switch (goal.pieceType!) {
          PieceType.apple => GardenTheme.berry,
          PieceType.pear => GardenTheme.gold,
          PieceType.drop => GardenTheme.sky,
          PieceType.flower => GardenTheme.blossom,
          PieceType.leaf => GardenTheme.emerald,
          PieceType.crate => const Color(0xFFD97706),
          PieceType.lemonade => const Color(0xFFFDE047),
        },
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF4A250B).withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            goal.isComplete ? '✓' : '${goal.remaining}',
            style: TextStyle(
              color: goal.isComplete ? const Color(0xFF86EFAC) : Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  void _toggleBooster(BoosterType type) {
    setState(() {
      _activeBooster = _activeBooster == type ? null : type;
      _game.setActiveBooster(_activeBooster);
    });
  }

  Widget _buildRightBoosterColumn() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 8, 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            children: [
              _CircleBooster(
                icon: Icons.hardware_rounded,
                badge: _activeBooster == BoosterType.shovel ? '!' : '${_vm.shovels}',
                active: _activeBooster == BoosterType.shovel,
                onTap: _vm.shovels > 0 ? () => _toggleBooster(BoosterType.shovel) : null,
              ),
              const SizedBox(height: 10),
              _CircleBooster(
                icon: Icons.grid_goldenratio_rounded,
                badge: _activeBooster == BoosterType.rake ? '!' : '$_rakesLeft',
                active: _activeBooster == BoosterType.rake,
                onTap: _rakesLeft > 0 ? () => _toggleBooster(BoosterType.rake) : null,
              ),
              const SizedBox(height: 10),
              _CircleBooster(
                icon: Icons.back_hand_rounded,
                badge: _activeBooster == BoosterType.glove ? '!' : '$_glovesLeft',
                active: _activeBooster == BoosterType.glove,
                onTap: _glovesLeft > 0 ? () => _toggleBooster(BoosterType.glove) : null,
              ),
            ],
          ),
          _CircleBooster(
            icon: Icons.undo_rounded,
            gold: true,
            onTap: _giveUpAndExit,
          ),
        ],
      ),
    );
  }

  Widget _buildWinOverlay() {
    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.72),
      child: Center(
        child: Container(
          width: 310,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: GardenTheme.cream,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: GardenTheme.gold, width: 3),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'SEVİYE TAMAMLANDI!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: GardenTheme.forestDark,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '+1 ★ Yıldız  •  +${_coinsDoubled ? _earnedCoins * 2 : _earnedCoins} Altın',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: GardenTheme.woodWarm,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              if (!_coinsDoubled) ...[
                ElevatedButton.icon(
                  onPressed: () async {
                    final ok = await _vm.watchAdToDoubleCoins(_earnedCoins);
                    if (ok && mounted) setState(() => _coinsDoubled = true);
                  },
                  icon: const Icon(Icons.play_circle_fill_rounded),
                  label: Text('REKLAM İZLE → 2x ALTIN (+$_earnedCoins)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GardenTheme.amber,
                    foregroundColor: GardenTheme.woodDark,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: const StadiumBorder(),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: GardenTheme.emerald,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'BAHÇEYE DÖN ★',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOutOfMovesOverlay() {
    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.74),
      child: Center(
        child: Container(
          width: 315,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: GardenTheme.cream,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: GardenTheme.berry, width: 2.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'HAMLE BİTTİ!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: GardenTheme.berry,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Çok yaklaştın! +5 ekstra hamle ile devam etmek ister misin?',
                textAlign: TextAlign.center,
                style: TextStyle(color: GardenTheme.woodDark, fontSize: 13),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: _watchAdForMoves,
                icon: const Icon(Icons.play_circle_filled_rounded),
                label: const Text('REKLAM İZLE → +5 HAMLE (ÜCRETSİZ)'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: GardenTheme.emerald,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: const StadiumBorder(),
                ),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: _vm.coins >= 90 ? _buyMovesWithCoins : null,
                icon: const Icon(Icons.monetization_on_rounded),
                label: Text('90 ALTIN → +5 HAMLE (Mevcut: ${_vm.coins})'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: GardenTheme.gold,
                  foregroundColor: GardenTheme.woodDark,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: const StadiumBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: _giveUpAndExit,
                child: const Text(
                  'Vazgeç (-1 Can)',
                  style: TextStyle(color: GardenTheme.woodWarm),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleBooster extends StatelessWidget {
  const _CircleBooster({
    required this.icon,
    required this.onTap,
    this.badge,
    this.active = false,
    this.gold = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String? badge;
  final bool active;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: gold || active
                    ? const [Color(0xFFFFE866), Color(0xFFE58C00)]
                    : const [Colors.white, Color(0xFFF3E7CE)],
              ),
              border: Border.all(color: const Color(0xFFD6A55C), width: 2.2),
              boxShadow: const [
                BoxShadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 3)),
              ],
            ),
            child: Icon(
              icon,
              color: gold || active ? const Color(0xFF4E2600) : const Color(0xFF2B6CB0),
              size: 22,
            ),
          ),
          if (badge != null)
            Positioned(
              right: -3,
              bottom: -3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: GardenTheme.emerald,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Text(
                  badge!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
