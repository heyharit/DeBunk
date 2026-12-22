# ==============================================================================
# DeBunk / Attendance Alchemist - ProGuard / R8 Optimization & Obfuscation Rules
# ==============================================================================

# --- Global Aggressive Optimizations ---
-optimizationpasses 5
-allowaccessmodification
-dontusemixedcaseclassnames
-dontskipnonpubliclibraryclasses
-verbose

# Strip debug log calls in release builds for smaller binary & faster execution
-assumenosideeffects class android.util.Log {
    public static boolean isLoggable(java.lang.String, int);
    public static int v(...);
    public static int d(...);
    public static int i(...);
}

# --- Flutter Core Rules ---
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugin.** { *; }

# --- Keep Annotations & Signatures for Serialization/Reflection ---
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes InnerClasses
-keepattributes EnclosingMethod

# --- Google Mobile Ads (AdMob) ---
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.ads.mediation.** { *; }

# --- Firebase & Google Play Services ---
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**
-dontwarn com.google.android.play.core.**

# --- RevenueCat (In-App Purchases) ---
-keep class com.revenuecat.purchases.** { *; }
-keep class com.android.billingclient.** { *; }

# --- WorkManager & Background Tasks ---
-keep class androidx.work.** { *; }
-keep class dev.fluttercommunity.workmanager.** { *; }
-keep class dev.fluttercommunity.plus.androidalarmmanager.** { *; }

# --- Local Notifications ---
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver { *; }
-keep class com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver { *; }
-keep class com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver { *; }
-keepclassmembers class com.dexterous.flutterlocalnotifications.** { *; }

# --- Java 8+ Desugared Time APIs ---
-keep class java.time.** { *; }
-keep class j$.time.** { *; }

# --- Home Widget ---
-keep class es.antonborri.home_widget.** { *; }
