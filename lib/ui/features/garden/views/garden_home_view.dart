import 'package:flutter/material.dart';

import '../../../../data/services/iap_service.dart';
import '../../../../domain/logic/level_catalog.dart';
import '../../../../domain/models/garden_models.dart';
import '../../../core/garden_theme.dart';
import '../../match3/views/match_level_view.dart';
import '../view_models/garden_app_view_model.dart';

/// Main Gardenscapes-style home screen: zoomable isometric mansion garden,
/// interactive renovation pins, Butler Kemal story bar, Task Tablet, and IAP Shop.
class GardenHomeView extends StatelessWidget {
  const GardenHomeView({super.key, required this.viewModel});

  final GardenAppViewModel viewModel;

  void _playNextLevel(BuildContext context) {
    if (!viewModel.canStartLevel) {
      _showNoLivesDialog(context);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MatchLevelView(
          appViewModel: viewModel,
          levelNumber: viewModel.currentLevel,
        ),
      ),
    );
  }

  void _showNoLivesDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: GardenTheme.cream,
        title: const Text(
          'Canın Kalmadı!',
          style: TextStyle(fontWeight: FontWeight.w900, color: GardenTheme.forestDark),
        ),
        content: const Text(
          'Yeni can 30 dakikada bir yenilenir. İstersen kısa bir reklam izleyerek hemen +1 Can kazanabilirsin!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Kapat'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              final ok = await viewModel.watchAdForLife();
              if (ctx.mounted) Navigator.pop(ctx);
              if (ok && context.mounted) {
                _playNextLevel(context);
              }
            },
            icon: const Icon(Icons.play_circle_fill_rounded),
            label: const Text('Reklam İzle (+1 Can)'),
            style: ElevatedButton.styleFrom(
              backgroundColor: GardenTheme.emerald,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _openTaskTablet(BuildContext context) {
    final task = viewModel.nextTask;
    if (task == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tüm bahçe görevleri tamamlandı!')),
      );
      return;
    }

    int selectedStyle = 0;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: GardenTheme.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final canAfford = viewModel.stars >= task.starCost;
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'GÖREV TABLETİ',
                    style: TextStyle(
                      color: GardenTheme.woodWarm.withValues(alpha: 0.8),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    task.title,
                    style: const TextStyle(
                      color: GardenTheme.forestDark,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(task.storyIntro, style: const TextStyle(color: GardenTheme.woodDark)),
                  const SizedBox(height: 16),
                  const Text(
                    '3 Stilden Birini Seç:',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: GardenTheme.forestDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: List.generate(task.styles.length, (idx) {
                      final st = task.styles[idx];
                      final active = idx == selectedStyle;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setModalState(() => selectedStyle = idx),
                          child: Container(
                            margin: EdgeInsets.only(right: idx < 2 ? 8 : 0),
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                            decoration: BoxDecoration(
                              color: active ? GardenTheme.parchment : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: active ? GardenTheme.emerald : Colors.black12,
                                width: active ? 2.4 : 1.0,
                              ),
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: Color(st.primaryHex),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Color(st.accentHex), width: 3),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  st.name,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: GardenTheme.woodDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: canAfford
                        ? () async {
                            await viewModel.completeGardenTask(task, selectedStyle);
                            if (ctx.mounted) Navigator.pop(ctx);
                          }
                        : () {
                            Navigator.pop(ctx);
                            _playNextLevel(context);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: canAfford ? GardenTheme.emerald : GardenTheme.amber,
                      foregroundColor: canAfford ? Colors.white : GardenTheme.woodDark,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      canAfford
                          ? '★ ${task.starCost} HARCA VE YENİLE'
                          : 'YILDIZ KAZAN (SEVİYE ${viewModel.currentLevel})',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openShop(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: GardenTheme.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'BAHÇE MAĞAZASI',
                    style: TextStyle(
                      color: GardenTheme.forestDark,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  TextButton(
                    onPressed: () => viewModel.iapService.restorePurchases(),
                    child: const Text('Geri Yükle'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...IapService.catalog.map((item) {
                final disabled = item.removesAds && viewModel.adsRemoved;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: item.badge != null
                          ? GardenTheme.gold
                          : Colors.black12,
                      width: item.badge != null ? 1.8 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  item.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: GardenTheme.forestDark,
                                  ),
                                ),
                                if (item.badge != null) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: GardenTheme.gold,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      item.badge!,
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                        color: GardenTheme.woodDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.subtitle,
                              style: const TextStyle(fontSize: 12, color: GardenTheme.woodWarm),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: disabled
                            ? null
                            : () async {
                                final granted = await viewModel.purchaseShopItem(item);
                                if (granted && ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(content: Text('${item.title} hesabına eklendi!')),
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: GardenTheme.emerald,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(
                          disabled ? 'ALINDI' : viewModel.iapService.priceFor(item),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          return Stack(
            children: [
              // 1. Zoomable / Pannable Isometric Mansion Garden Illustration
              Positioned.fill(
                child: InteractiveViewer(
                  minScale: 1.0,
                  maxScale: 2.6,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            'assets/images/garden_bg.jpg',
                            fit: BoxFit.cover,
                          ),
                          // Interactive renovation landmark pins
                          ...LevelCatalog.gardenTasks.map((task) {
                            final chosenIdx = viewModel.builtTasks[task.id];
                            final isBuilt = chosenIdx != null;
                            final isNext = viewModel.nextTask?.id == task.id;
                            final style = isBuilt ? task.styles[chosenIdx] : null;
                            return Positioned(
                              left: constraints.maxWidth * task.mapX - 24,
                              top: constraints.maxHeight * task.mapY - 24,
                              child: GestureDetector(
                                onTap: () => _openTaskTablet(context),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 250),
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isBuilt
                                        ? Color(style!.primaryHex).withValues(alpha: 0.94)
                                        : (isNext ? GardenTheme.gold : Colors.white.withValues(alpha: 0.85)),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: isBuilt ? Color(style!.accentHex) : GardenTheme.woodDark,
                                      width: 2,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 3)),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        isBuilt ? Icons.check_circle_rounded : Icons.star_rounded,
                                        size: 16,
                                        color: isBuilt ? GardenTheme.forestDark : GardenTheme.woodDark,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        isBuilt ? style!.name : '${task.starCost}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w900,
                                          color: GardenTheme.woodDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      );
                    },
                  ),
                ),
              ),

              // 2. Top Economy HUD (Lives, Stars, Coins, Daily Gift)
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      _TopBadge(
                        icon: Icons.favorite_rounded,
                        iconColor: GardenTheme.berry,
                        text: viewModel.hasUnlimitedLives ? '∞' : '${viewModel.lives}',
                      ),
                      const SizedBox(width: 8),
                      _TopBadge(
                        icon: Icons.star_rounded,
                        iconColor: GardenTheme.gold,
                        text: '${viewModel.stars}',
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => _openShop(context),
                        child: _TopBadge(
                          icon: Icons.monetization_on_rounded,
                          iconColor: GardenTheme.amber,
                          text: '${viewModel.coins} +',
                        ),
                      ),
                      const Spacer(),
                      if (viewModel.canClaimDaily)
                        ElevatedButton.icon(
                          onPressed: () async {
                            final bonus = await viewModel.claimDailyReward();
                            if (context.mounted && bonus > 0) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Günlük Ödül: +$bonus Altın!')),
                              );
                            }
                          },
                          icon: const Icon(Icons.card_giftcard_rounded, size: 16),
                          label: const Text('Ödül'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: GardenTheme.blossom,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // 3. Bottom Butler Kemal Dialogue + Task & Play Action Bar
              Positioned(
                left: 12,
                right: 12,
                bottom: 14,
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Butler Kemal dialogue card
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: GardenTheme.cream.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: GardenTheme.gold, width: 2),
                          boxShadow: const [
                            BoxShadow(color: Colors.black38, blurRadius: 12),
                          ],
                        ),
                        child: Row(
                          children: [
                            ClipOval(
                              child: Image.asset(
                                'assets/images/butler_portrait.jpg',
                                width: 54,
                                height: 54,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Bahçıvan Kemal',
                                    style: TextStyle(
                                      color: GardenTheme.emerald,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    viewModel.butlerMessage,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: GardenTheme.woodDark,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Action row: Task Tablet + Shop + Play Level
                      Row(
                        children: [
                          ElevatedButton.icon(
                            onPressed: () => _openTaskTablet(context),
                            icon: const Icon(Icons.assignment_rounded),
                            label: Text(
                              viewModel.nextTask != null
                                  ? 'Görev (★${viewModel.nextTask!.starCost})'
                                  : 'Tamam ✓',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: GardenTheme.cream,
                              foregroundColor: GardenTheme.forestDark,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _playNextLevel(context),
                              icon: const Icon(Icons.play_arrow_rounded, size: 26),
                              label: Text(
                                'SEVİYE ${viewModel.currentLevel}',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: GardenTheme.emerald,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                elevation: 6,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TopBadge extends StatelessWidget {
  const _TopBadge({
    required this.icon,
    required this.iconColor,
    required this.text,
  });

  final IconData icon;
  final Color iconColor;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: GardenTheme.woodDark.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: GardenTheme.gold.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 17),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
