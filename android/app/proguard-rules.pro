# Keep Google Play Billing and AdMob classes intact during R8 shrinking
-keep class com.android.billingclient.api.** { *; }
-keep class com.google.android.gms.ads.** { *; }
