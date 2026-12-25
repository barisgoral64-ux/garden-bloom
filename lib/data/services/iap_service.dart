import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../core/config/monetization_config.dart';
import '../../domain/models/garden_models.dart';

/// Handles Google Play Billing & App Store In-App Purchases.
class IapService {
  IapService({InAppPurchase? iap}) : _iap = iap ?? InAppPurchase.instance;

  final InAppPurchase _iap;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  final Map<String, ProductDetails> _storeProducts = {};
  bool _storeAvailable = false;

  static const List<ShopItem> catalog = [
    ShopItem(
      sku: MonetizationConfig.skuStarterBundle,
      title: 'Bahçe Başlangıç Paketi',
      subtitle: '1.000 Altın + 3 Kürek + 2 Saat Sınırsız Can',
      fallbackPrice: '₺49,99',
      coins: 1000,
      shovels: 3,
      unlimitedLivesHours: 2,
      badge: 'EN POPÜLER',
    ),
    ShopItem(
      sku: MonetizationConfig.skuRemoveAds,
      title: 'Reklamları Kaldır',
      subtitle: 'Tüm geçiş reklamlarını kalıcı olarak kapat + 250 Altın',
      fallbackPrice: '₺79,99',
      coins: 250,
      removesAds: true,
      badge: 'KALICI',
    ),
    ShopItem(
      sku: MonetizationConfig.skuCoins500,
      title: 'Avuç Dolusu Altın',
      subtitle: '500 Altın — Ekstra hamle ve güçlendiriciler için',
      fallbackPrice: '₺29,99',
      coins: 500,
    ),
    ShopItem(
      sku: MonetizationConfig.skuCoins1500,
      title: 'Bahçıvan Sandığı',
      subtitle: '1.500 Altın + 2 Kürek',
      fallbackPrice: '₺89,99',
      coins: 1500,
      shovels: 2,
      badge: '%25 AVANTAJ',
    ),
  ];

  bool get isStoreAvailable => _storeAvailable;

  String priceFor(ShopItem item) {
    return _storeProducts[item.sku]?.price ?? item.fallbackPrice;
  }

  Future<void> initialize({
    required Future<void> Function(ShopItem item) onItemGranted,
  }) async {
    if (kIsWeb) return;
    try {
      _storeAvailable = await _iap.isAvailable();
      if (!_storeAvailable) return;

      _subscription = _iap.purchaseStream.listen((purchases) async {
        for (final purchase in purchases) {
          if (purchase.status == PurchaseStatus.purchased ||
              purchase.status == PurchaseStatus.restored) {
            final item = catalog.firstWhere(
              (c) => c.sku == purchase.productID,
              orElse: () => catalog.first,
            );
            await onItemGranted(item);
          }
          if (purchase.pendingCompletePurchase) {
            await _iap.completePurchase(purchase);
          }
        }
      });

      final response = await _iap.queryProductDetails(
        MonetizationConfig.allProductIds,
      );
      for (final product in response.productDetails) {
        _storeProducts[product.id] = product;
      }
    } catch (_) {
      _storeAvailable = false;
    }
  }

  /// Initiates a Google Play / App Store purchase flow.
  /// In debug mode when Play Store products aren't configured yet, returns true
  /// so the caller can simulate granting the item for local QA.
  Future<bool> buyItem(ShopItem item) async {
    final details = _storeProducts[item.sku];
    if (_storeAvailable && details != null) {
      final param = PurchaseParam(productDetails: details);
      if (item.removesAds) {
        await _iap.buyNonConsumable(purchaseParam: param);
      } else {
        await _iap.buyConsumable(purchaseParam: param);
      }
      return false; // Grant will arrive via purchaseStream
    }
    return kDebugMode;
  }

  Future<void> restorePurchases() async {
    if (_storeAvailable) {
      await _iap.restorePurchases();
    }
  }

  void dispose() {
    _subscription?.cancel();
  }
}
