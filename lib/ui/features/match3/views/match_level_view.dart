import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../../../../domain/logic/garden_match_engine.dart';
import '../../../../domain/logic/level_catalog.dart';
import '../../../../domain/models/garden_models.dart';
import '../../../core/garden_theme.dart';
import '../../garden/view_models/garden_app_view_model.dart';
import '../flame/garden_match_game.dart';

/// Gardenscapes-style Match-3 level screen with goals, Rainbow Blast meter,
/// Shovel booster, and AdMob Rewarded Ad / Coin monetization prompts.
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
  bool _shovelArmed = false;
  bool _winHandled = false;
  int _earnedCoins = 0;
  bool _coinsDoubled = false;

  GardenAppViewModel get _vm => widget.appViewModel;

  @override
  void initState() {
    super.initState();
    _initLevel();
  }

  void _initLevel() {
    final def = LevelCatalog.getLevel(widget.levelNumber);
    _engine = GardenMatchEngine(definition: def);
    _game = GardenMatchGame(
      engine: _engine,
      onStateChanged: _handleBoardChanged,
      onShovelConsumed: () async {
        await _vm.consumeShovel();
        if (mounted) setState(() => _shovelArmed = false);
      },
    );
    _winHandled = false;
    _earnedCoins = 0;
    _coinsDoubled = false;
  }

  Future<void> _handleBoardChanged() async {
    if (!mounted) return;
    if (_engine.isWon && !_winHandled) {
      _winHandled = true;
      final reward = await _vm.onLevelWon(leftoverMoves: _engine.movesLeft);
      if (mounted) {
        setState(() => _earnedCoins = reward);
      }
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
      backgroundColor: GardenTheme.woodDark,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _buildTopBar(),
                if (_engine.definition.tip != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: Text(
                      _engine.definition.tip!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: GardenTheme.parchment,
                        fontSize: 12,
                      ),
                    ),
                  ),
                Expanded(child: GameWidget(game: _game)),
                _buildBottomBoosters(),
              ],
            ),
            if (_engine.isWon) _buildWinOverlay(),
            if (_engine.isLost) _buildOutOfMovesOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: GardenTheme.woodWarm,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: GardenTheme.gold.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: _giveUpAndExit,
            icon: const Icon(Icons.close_rounded, color: GardenTheme.cream),
            tooltip: 'Çık',
          ),
          // Moves counter
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _engine.movesLeft <= 5 ? GardenTheme.berry : GardenTheme.amber,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'HAMLE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${_engine.movesLeft}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Goal chips
          Expanded(
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.center,
              children: _engine.goals.map(_buildGoalChip).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalChip(LevelGoal goal) {
    final label = goal.isGrassGoal
        ? 'Çimen'
        : switch (goal.pieceType!) {
            PieceType.apple => 'Elma',
            PieceType.pear => 'Armut',
            PieceType.drop => 'Damla',
            PieceType.flower => 'Çiçek',
            PieceType.leaf => 'Yaprak',
            PieceType.crate => 'Kasa',
          };
    final dotColor = goal.isGrassGoal
        ? GardenTheme.leafLight
        : switch (goal.pieceType!) {
            PieceType.apple => GardenTheme.berry,
            PieceType.pear => GardenTheme.gold,
            PieceType.drop => GardenTheme.sky,
            PieceType.flower => GardenTheme.blossom,
            PieceType.leaf => GardenTheme.emerald,
            PieceType.crate => const Color(0xFFD97706),
          };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: GardenTheme.woodDark.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            goal.isComplete ? '$label ✓' : '$label: ${goal.remaining}',
            style: TextStyle(
              color: goal.isComplete ? GardenTheme.leafLight : GardenTheme.cream,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBoosters() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        children: [
          // Rainbow Blast charge meter
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Gökkuşağı Patlaması %${_engine.rainbowCharge}',
                  style: const TextStyle(
                    color: GardenTheme.parchment,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: _engine.rainbowCharge / 100.0,
                    minHeight: 8,
                    backgroundColor: GardenTheme.woodWarm,
                    valueColor: const AlwaysStoppedAnimation<Color>(GardenTheme.gold),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          // Shovel booster button
          ElevatedButton.icon(
            onPressed: _vm.shovels > 0
                ? () {
                    setState(() {
                      _shovelArmed = !_shovelArmed;
                      _game.setShovelArmed(_shovelArmed);
                    });
                  }
                : null,
            icon: const Icon(Icons.hardware_rounded, size: 18),
            label: Text(_shovelArmed ? 'TAŞ SEÇ!' : 'Kürek (${_vm.shovels})'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _shovelArmed ? GardenTheme.gold : GardenTheme.emerald,
              foregroundColor: _shovelArmed ? GardenTheme.woodDark : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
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
            borderRadius: BorderRadius.circular(24),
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
            borderRadius: BorderRadius.circular(24),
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
