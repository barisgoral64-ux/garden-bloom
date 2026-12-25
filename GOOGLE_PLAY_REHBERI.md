# Garden Bloom — GitHub + Google Play Yayınlama & Para Kazanma Rehberi

Bu proje, **Google Play Store**'da yayınlanıp **AdMob Reklamları + Uygulama İçi Satın Alma (IAP)** ile gelir elde etmeye hazır şekilde yapılandırılmıştır.

---

## 1. GitHub'a Yükle ve Bulutta Otomatik APK Al (`barisgoral64-ux`)

Bilgisayarına Flutter veya Android Studio kurmadan bile, kodu GitHub'a attığında **GitHub Actions** otomatik olarak hem telefonuna kurabileceğin `.apk` hem de Google Play'e yükleyeceğin `.aab` dosyasını derler!

1. GitHub'da **`garden-bloom`** adında yeni bir repo oluştur (`https://github.com/new` — boş olsun, README ekleme).
2. PowerShell'de şu komutları çalıştır:
   ```powershell
   cd C:\Users\BARIŞ\.gemini\antigravity\scratch\garden_bloom
   git remote add origin https://github.com/barisgoral64-ux/garden-bloom.git
   git branch -M main
   git push -u origin main
   ```
3. GitHub'da repo sayfandaki **Actions** sekmesine gir → **Android APK & Play Store AAB Build** tamamlanınca en alttaki **Artifacts** bölümünden `garden-bloom-android-apk` dosyasını indirip Android telefonuna kurup hemen test et!

---

## 2. Para Kazanma Kurulumu (AdMob + Google Play IAP)

### A) Google AdMob (Ödüllü & Geçiş Reklamları)
1. [admob.google.com](https://admob.google.com) adresinde ücretsiz hesap aç ve yeni bir Android uygulaması ekle (**Garden Bloom**).
2. İki reklam birimi oluştur:
   - **Rewarded (Ödüllü Reklam)** → +5 Hamle, +1 Can, 2x Altın için (en çok kazandıran reklam türü!)
   - **Interstitial (Geçiş Reklamı)** → her 3 seviyede bir gösterilir.
3. Aldığın gerçek ID'leri şu iki dosyaya yapıştır:
   - `android/app/src/main/AndroidManifest.xml` → `com.google.android.gms.ads.APPLICATION_ID`
   - `lib/core/config/monetization_config.dart` → `_androidProdRewarded`, `_androidProdInterstitial` ve `useTestAds = false` yap.

### B) Google Play Uygulama İçi Satın Alma (Mağaza Paketleri)
Google Play Console → **Para Kazanma → Uygulama içi ürünler** bölümünde şu 4 ürün kimliğini (SKU) aynı isimle oluştur:
- `gb_starter_bundle` — Bahçe Başlangıç Paketi (Tüketilebilir)
- `gb_remove_ads` — Reklamları Kaldır (Tüketilemez / Kalıcı)
- `gb_coins_500` — 500 Altın (Tüketilebilir)
- `gb_coins_1500` — 1.500 Altın + 2 Kürek (Tüketilebilir)

---

## 3. Google Play'e Yükleme İçin İmzalama (Keystore) ve Yayınlama

1. **Google Play Console** geliştirici hesabı aç (\$25 tek seferlik kayıt ücreti).
2. İmza anahtarı (keystore) üret (Java yüklü herhangi bir terminalde):
   ```powershell
   keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
3. Bu anahtarı GitHub'a güvenle ekle (**Repo → Settings → Secrets and variables → Actions**):
   - `ANDROID_KEYSTORE_BASE64`: `upload-keystore.jks` dosyasının Base64 metni (`[Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-keystore.jks"))`)
   - `ANDROID_KEY_ALIAS`: `upload`
   - `ANDROID_KEY_PASSWORD`: belirlediğin şifre
   - `ANDROID_STORE_PASSWORD`: belirlediğin şifre
4. GitHub Actions tekrar çalıştığında oluşan imzalı **`garden-bloom-playstore-aab`** (`app-release.aab`) dosyasını Google Play Console → **Üretim / Kapalı Test** ekranına yükle.
5. Mağaza girişi için:
   - **512x512 Uygulama İkonu**, ekran görüntüleri, kısa/uzun açıklama ekle.
   - **Gizlilik Politikası (Privacy Policy)** URL'si ekle (GitHub Pages veya ücretsiz bir site üzerinden AdMob + Google Play Billing kullandığını belirten basit bir sayfa yeterlidir).
   - **Veri Güvenliği (Data Safety)** formunda AdMob reklam verisi kullanımını işaretle.
