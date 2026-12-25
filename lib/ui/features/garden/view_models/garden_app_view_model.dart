import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/player_progress_repository.dart';
import '../../../data/services/ad_service.dart';
import '../../../data/services/iap_service.dart';
import '../../../domain/logic/level_catalog.dart';
import '../../../domain/models/garden_models.dart';

/// Central application ViewModel managing the Gardenscapes meta-game:
/// garden renovation, butler story dialogue, 5-heart lives, daily rewards,
/// AdMob rewarded ads, and Google Play IAP store.
class GardenAppViewModel extends ChangeNotifier {
  GardenAppViewModel({
    required PlayerProgressRepository progressRepo,
    required AdService adService,
    required IapService iapService,
  })  : _repo = progressRepo,
        _ads = adService,
        _iap = iapService;

  final PlayerProgressRepository _repo;
  final AdService _ads;
  final IapService _iap;

  int _stars = 1;
  int _coins = 200;
  int _currentLevel = 1;
  int _lives = PlayerProgressRepository.maxLives;
  int _lastLifeMs = DateTime.now().millisecondsSinceEpoch;
  int _unlimitedUntilMs = 0;
  int _shovels = 2;
  bool _adsRemoved = false;
  Map<String, int> _builtTasks = {};
  int _dailyStreak = 0;
  bool _canClaimDaily = false;
  String _butlerMessage =
      'Hoş geldin! Elindeki 1 ★ ile çeşmeyi onarıp bahçemizi canlandıralım!';

  Timer? _lifeTicker;

  int get stars => _stars;
  int get coins => _coins;
  int get currentLevel => _currentLevel;
  int get lives => _lives;
  int get shovels => _shovels;
  bool get adsRemoved => _adsRemoved;
  Map<String, int> get builtTasks => Map.unmodifiable(_builtTasks);
  int get dailyStreak => _dailyStreak;
  bool get canClaimDaily => _canClaimDaily;
  String get butlerMessage => _butlerMessage;
  IapService get iapService => _iap;

  bool get hasUnlimitedLives =>
      DateTime.now().millisecondsSinceEpoch < _unlimitedUntilMs;

  bool get canStartLevel => hasUnlimitedLives || _lives > 0;

  GardenTask? get nextTask {
    for (final task in LevelCatalog.gardenTasks) {
      if (!_builtTasks.containsKey(task.id)) return task;
    }
    return null;
  }

  double get gardenCompletionRatio {
    return _builtTasks.length / LevelCatalog.gardenTasks.length;
  }

  Duration get timeUntilNextLife {
    if (hasUnlimitedLives || _lives >= PlayerProgressRepository.maxLives) {
      return Duration.zero;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final elapsed = Duration(milliseconds: now - _lastLifeMs);
    final rem = PlayerProgressRepository.lifeRegenDuration - elapsed;
    return rem.isNegative ? Duration.zero : rem;
  }

  Future<void> initialize() async {
    _stars = await _repo.getStars();
    _coins = await _repo.getCoins();
    _currentLevel = await _repo.getCurrentLevel();
    _lives = await _repo.getLives();
    _lastLifeMs = await _repo.getLastLifeEpochMs();
    _unlimitedUntilMs = await _repo.getUnlimitedUntilMs();
    _shovels = await _repo.getShovels();
    _adsRemoved = await _repo.getAdsRemoved();
    _builtTasks = await _repo.getBuiltTasks();
    _dailyStreak = await _repo.getDailyStreak();

    final lastDay = await _repo.getLastDailyDate();
    _canClaimDaily = lastDay != _todayIso();

    _refreshRegeneratedLives();
    _updateButlerPrompt();

    await _ads.initialize();
    await _iap.initialize(onItemGranted: _grantShopItem);

    _lifeTicker?.cancel();
    _lifeTicker = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _refreshRegeneratedLives(),
    );

    notifyListeners();
  }

  String _todayIso() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  void _refreshRegeneratedLives() {
    if (_lives >= PlayerProgressRepository.maxLives) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final regenMs = PlayerProgressRepository.lifeRegenDuration.inMilliseconds;
    final gained = (now - _lastLifeMs) ~/ regenMs;
    if (gained > 0) {
      _lives = (_lives + gained).clamp(0, PlayerProgressRepository.maxLives);
      _lastLifeMs = _lives >= PlayerProgressRepository.maxLives
          ? now
          : _lastLifeMs + gained * regenMs;
      _repo.setLives(_lives);
      _repo.setLastLifeEpochMs(_lastLifeMs);
      notifyListeners();
    }
  }

  void _updateButlerPrompt() {
    final next = nextTask;
    if (next == null) {
      _butlerMessage =
          'Muhteşem! Malikâne bahçesi yeniden parlıyor. Yeni seviyelerle rekor kır!';
    } else if (_stars >= next.starCost) {
      _butlerMessage = next.storyIntro;
    } else {
      _butlerMessage =
          '${next.title} için ${next.starCost} ★ gerekiyor. Seviye $_currentLevel seni bekliyor!';
    }
  }

  Future<bool> completeGardenTask(GardenTask task, int styleIndex) async {
    if (_stars < task.starCost) return false;
    _stars -= task.starCost;
    _builtTasks = {..._builtTasks, task.id: styleIndex};
    _butlerMessage = task.storyComplete;
    await _repo.setStars(_stars);
    await _repo.saveBuiltTasks(_builtTasks);
    notifyListeners();
    return true;
  }

  Future<bool> consumeLifeOnLoss() async {
    if (hasUnlimitedLives) return true;
    if (_lives <= 0) return false;
    if (_lives == PlayerProgressRepository.maxLives) {
      _lastLifeMs = DateTime.now().millisecondsSinceEpoch;
      await _repo.setLastLifeEpochMs(_lastLifeMs);
    }
    _lives--;
    await _repo.setLives(_lives);
    notifyListeners();
    return true;
  }

  Future<void> consumeShovel() async {
    if (_shovels <= 0) return;
    _shovels--;
    await _repo.setShovels(_shovels);
    notifyListeners();
  }

  Future<int> onLevelWon({required int leftoverMoves}) async {
    final completedLevel = _currentLevel;
    final coinReward = 60 + leftoverMoves * 8;
    _stars += 1;
    _coins += coinReward;
    _currentLevel += 1;

    await _repo.setStars(_stars);
    await _repo.setCoins(_coins);
    await _repo.setCurrentLevel(_currentLevel);
    _updateButlerPrompt();
    notifyListeners();

    await _ads.maybeShowInterstitial(
      completedLevel: completedLevel,
      adsRemoved: _adsRemoved,
    );
    return coinReward;
  }

  /// Spend 90 coins for +5 extra moves when out of moves.
  Future<bool> buyExtraMovesWithCoins({int cost = 90}) async {
    if (_coins < cost) return false;
    _coins -= cost;
    await _repo.setCoins(_coins);
    notifyListeners();
    return true;
  }

  /// Rewarded Ad: watch to earn +5 extra moves on a failed level.
  Future<bool> watchAdForExtraMoves() async {
    return _ads.showRewardedAd(onRewardEarned: () {});
  }

  /// Rewarded Ad: watch to double coins earned after a level win.
  Future<bool> watchAdToDoubleCoins(int baseReward) async {
    return _ads.showRewardedAd(
      onRewardEarned: () {
        _coins += baseReward;
        _repo.setCoins(_coins);
        notifyListeners();
      },
    );
  }

  /// Rewarded Ad: watch to earn +1 heart when out of lives.
  Future<bool> watchAdForLife() async {
    return _ads.showRewardedAd(
      onRewardEarned: () {
        _lives = (_lives + 1).clamp(0, PlayerProgressRepository.maxLives);
        _repo.setLives(_lives);
        notifyListeners();
      },
    );
  }

  /// Claim daily streak reward (coins + occasional shovel).
  Future<int> claimDailyReward() async {
    if (!_canClaimDaily) return 0;
    _dailyStreak = (_dailyStreak % 7) + 1;
    final bonusCoins = 50 + _dailyStreak * 25;
    _coins += bonusCoins;
    if (_dailyStreak == 3 || _dailyStreak == 7) {
      _shovels += 1;
      await _repo.setShovels(_shovels);
    }
    _canClaimDaily = false;
    await _repo.setCoins(_coins);
    await _repo.setDailyStreak(_dailyStreak);
    await _repo.setLastDailyDate(_todayIso());
    notifyListeners();
    return bonusCoins;
  }

  /// Initiates Google Play / App Store purchase for [item].
  Future<bool> purchaseShopItem(ShopItem item) async {
    final simulatedGrant = await _iap.buyItem(item);
    if (simulatedGrant) {
      await _grantShopItem(item);
      return true;
    }
    return false;
  }

  Future<void> _grantShopItem(ShopItem item) async {
    if (item.coins > 0) {
      _coins += item.coins;
      await _repo.setCoins(_coins);
    }
    if (item.shovels > 0) {
      _shovels += item.shovels;
      await _repo.setShovels(_shovels);
    }
    if (item.unlimitedLivesHours > 0) {
      final now = DateTime.now().millisecondsSinceEpoch;
      final base = _unlimitedUntilMs > now ? _unlimitedUntilMs : now;
      _unlimitedUntilMs = base + Duration(hours: item.unlimitedLivesHours).inMilliseconds;
      await _repo.setUnlimitedUntilMs(_unlimitedUntilMs);
    }
    if (item.removesAds) {
      _adsRemoved = true;
      await _repo.setAdsRemoved(true);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _lifeTicker?.cancel();
    _ads.dispose();
    _iap.dispose();
    super.dispose();
  }
}
