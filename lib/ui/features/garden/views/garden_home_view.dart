import 'package:flutter/material.dart';

import '../../../../data/services/iap_service.dart';
import '../../../../domain/logic/level_catalog.dart';
import '../../../core/garden_theme.dart';
import '../../match3/views/match_level_view.dart';
import '../view_models/garden_app_view_model.dart';

/// Landscape Gardenscapes-style home screen: wide isometric mansion garden,
/// top wooden resource pills, bottom-left turquoise Task Tablet & Shop buttons,
/// and the signature golden-orange triangular Play button on bottom-right.
class GardenHomeView extends StatefulWidget {
  const GardenHomeView({super.key, required this.viewModel});

  final GardenAppViewModel viewModel;

  @override
  State<GardenHomeView> createState() => _GardenHomeViewState();
}

class _GardenHomeViewState extends State<GardenHomeView> {
  bool _showButlerBubble = true;

  GardenAppViewModel get viewModel => widget.viewModel;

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
          'Yeni can 30 dakikada bir yenilenir. Kısa bir reklam izleyerek hemen +1 Can kazanabilirsin!',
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
              if (ok && context.mounted) _playNextLevel(context);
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
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final canAfford = viewModel.stars >= task.starCost;
            return Dialog(
              backgroundColor: GardenTheme.cream,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: const BorderSide(color: Color(0xFFC98B42), width: 3),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'GÖREV TABLETİ',
                            style: TextStyle(
                              color: GardenTheme.woodWarm,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.4,
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(ctx),
                            icon: const Icon(Icons.close_rounded, size: 20),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        task.title,
                        style: const TextStyle(
                          color: GardenTheme.forestDark,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        task.storyIntro,
                        style: const TextStyle(color: GardenTheme.woodDark, fontSize: 12.5),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: List.generate(task.styles.length, (idx) {
                          final st = task.styles[idx];
                          final active = idx == selectedStyle;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () => setModalState(() => selectedStyle = idx),
                              child: Container(
                                margin: EdgeInsets.only(right: idx < 2 ? 8 : 0),
                                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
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
                                      width: 26,
                                      height: 26,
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
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: canAfford
                            ? () async {
                                await viewModel.completeGardenTask(task, selectedStyle);
                                if (mounted) setState(() => _showButlerBubble = true);
                                if (ctx.mounted) Navigator.pop(ctx);
                              }
                            : () {
                                Navigator.pop(ctx);
                                _playNextLevel(context);
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: canAfford ? GardenTheme.emerald : GardenTheme.amber,
                          foregroundColor: canAfford ? Colors.white : GardenTheme.woodDark,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: const StadiumBorder(),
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
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openShop(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: GardenTheme.cream,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFFC98B42), width: 3),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460, maxHeight: 360),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'BAHÇE MAĞAZASI',
                      style: TextStyle(
                        color: GardenTheme.forestDark,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Row(
                      children: [
                        TextButton(
                          onPressed: () => viewModel.iapService.restorePurchases(),
                          child: const Text('Geri Yükle'),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded, size: 20),
                        ),
                      ],
                    ),
                  ],
                ),
                Expanded(
                  child: ListView(
                    children: IapService.catalog.map((item) {
                      final disabled = item.removesAds && viewModel.adsRemoved;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: item.badge != null ? GardenTheme.gold : Colors.black12,
                            width: item.badge != null ? 1.8 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: GardenTheme.forestDark,
                                    ),
                                  ),
                                  Text(
                                    item.subtitle,
                                    style: const TextStyle(fontSize: 11.5, color: GardenTheme.woodWarm),
                                  ),
                                ],
                              ),
                            ),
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
                                shape: const StadiumBorder(),
                              ),
                              child: Text(
                                disabled ? 'ALINDI' : viewModel.iapService.priceFor(item),
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          final next = viewModel.nextTask;
          final hasTaskReady = next != null && viewModel.stars >= next.starCost;

          return Stack(
            children: [
              // 1. Wide Landscape Zoomable Isometric Mansion Garden
              Positioned.fill(
                child: InteractiveViewer(
                  minScale: 1.0,
                  maxScale: 2.8,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset('assets/images/garden_bg.jpg', fit: BoxFit.cover),
                          ...LevelCatalog.gardenTasks.map((task) {
                            final chosenIdx = viewModel.builtTasks[task.id];
                            final isBuilt = chosenIdx != null;
                            final isNext = next?.id == task.id;
                            if (!isBuilt && !isNext) return const SizedBox.shrink();
                            final style = isBuilt ? task.styles[chosenIdx] : null;
                            return Positioned(
                              left: constraints.maxWidth * task.mapX - 30,
                              top: constraints.maxHeight * task.mapY - 18,
                              child: GestureDetector(
                                onTap: () => _openTaskTablet(context),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: isBuilt
                                        ? Color(style!.primaryHex).withValues(alpha: 0.94)
                                        : GardenTheme.gold,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: isBuilt ? Color(style!.accentHex) : GardenTheme.woodDark,
                                      width: 2,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 3)),
                                    ],
                                  ),
                                  child: Text(
                                    isBuilt ? '✓ ${style!.name}' : '★ ${task.starCost}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      color: GardenTheme.woodDark,
                                    ),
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

              // 2. Top Landscape Resource Bar (Gardenscapes warm brown/gold pills)
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    children: [
                      _WoodResourcePill(
                        icon: Icons.favorite_rounded,
                        iconColor: GardenTheme.berry,
                        text: viewModel.hasUnlimitedLives
                            ? '∞'
                            : (viewModel.lives >= 5 ? '5 Full' : '${viewModel.lives}'),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () => _openShop(context),
                        child: _WoodResourcePill(
                          icon: Icons.monetization_on_rounded,
                          iconColor: GardenTheme.gold,
                          text: '${viewModel.coins}',
                          showPlus: true,
                        ),
                      ),
                      const Spacer(),
                      _WoodResourcePill(
                        icon: Icons.star_rounded,
                        iconColor: GardenTheme.gold,
                        text: '${viewModel.stars}',
                      ),
                      if (viewModel.canClaimDaily) ...[
                        const SizedBox(width: 10),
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
                            shape: const StadiumBorder(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // 3. Dismissible Butler Kemal Speech Toast (Top-Center/Bottom-Center)
              if (_showButlerBubble)
                Positioned(
                  left: 110,
                  right: 130,
                  bottom: 16,
                  child: SafeArea(
                    top: false,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: GardenTheme.cream.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFC98B42), width: 2.2),
                        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 10)],
                      ),
                      child: Row(
                        children: [
                          ClipOval(
                            child: Image.asset(
                              'assets/images/butler_portrait.jpg',
                              width: 40,
                              height: 40,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              viewModel.butlerMessage,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: GardenTheme.woodDark,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => setState(() => _showButlerBubble = false),
                            icon: const Icon(Icons.close_rounded, size: 18, color: GardenTheme.woodWarm),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // 4. Bottom-Left Turquoise Square Buttons (Tasks + Shop)
              Positioned(
                left: 16,
                bottom: 14,
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      _SquareGardenButton(
                        icon: Icons.assignment_rounded,
                        badge: hasTaskReady ? '1' : null,
                        onTap: () => _openTaskTablet(context),
                      ),
                      const SizedBox(width: 10),
                      _SquareGardenButton(
                        icon: Icons.storefront_rounded,
                        onTap: () => _openShop(context),
                      ),
                    ],
                  ),
                ),
              ),

              // 5. Bottom-Right Signature Gardenscapes Golden-Orange Triangular Play Button!
              Positioned(
                right: 18,
                bottom: 14,
                child: SafeArea(
                  top: false,
                  child: GestureDetector(
                    onTap: () => _playNextLevel(context),
                    child: SizedBox(
                      width: 82,
                      height: 76,
                      child: CustomPaint(
                        painter: _PlayTrianglePainter(),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 10),
                            child: Text(
                              '${viewModel.currentLevel}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                shadows: [
                                  Shadow(color: Color(0xFF9A4D00), blurRadius: 4, offset: Offset(0, 2)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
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

class _WoodResourcePill extends StatelessWidget {
  const _WoodResourcePill({
    required this.icon,
    required this.iconColor,
    required this.text,
    this.showPlus = false,
  });

  final IconData icon;
  final Color iconColor;
  final String text;
  final bool showPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFA86A36), Color(0xFF6B3D18)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5B46C), width: 2),
        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 3))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
          ),
          if (showPlus) ...[
            const SizedBox(width: 6),
            Container(
              width: 18,
              height: 18,
              decoration: const BoxDecoration(
                color: GardenTheme.emerald,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add_rounded, color: Colors.white, size: 14),
            ),
          ],
        ],
      ),
    );
  }
}

class _SquareGardenButton extends StatelessWidget {
  const _SquareGardenButton({
    required this.icon,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF56D8EC), Color(0xFF1A94B8)],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE9BA72), width: 3),
              boxShadow: const [
                BoxShadow(color: Colors.black45, blurRadius: 8, offset: Offset(0, 4)),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
          if (badge != null)
            Positioned(
              right: -4,
              top: -4,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: GardenTheme.berry,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Center(
                  child: Text(
                    badge!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PlayTrianglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.14, size.height * 0.08)
      ..quadraticBezierTo(size.width * 0.14, 0, size.width * 0.28, size.height * 0.05)
      ..lineTo(size.width * 0.90, size.height * 0.42)
      ..quadraticBezierTo(size.width * 1.0, size.height * 0.50, size.width * 0.90, size.height * 0.58)
      ..lineTo(size.width * 0.28, size.height * 0.95)
      ..quadraticBezierTo(size.width * 0.14, size.height, size.width * 0.14, size.height * 0.90)
      ..close();

    canvas.drawShadow(path, Colors.black54, 8, false);
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFEC61), Color(0xFFFFAE12), Color(0xFFE67E00)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFFFF5B8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
