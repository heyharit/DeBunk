# --- Flutter (minimal safe rules) ---
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.plugin.** { *; }

# --- Google Mobile Ads (AdMob) ---
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.ads.mediation.** { *; }

# --- Firebase ---
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**

# --- Google Play Services ---
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**

# --- RevenueCat ---
-keep class com.revenuecat.purchases.** { *; }
-keep class com.android.billingclient.** { *; }

# --- WorkManager ---
-keep class androidx.work.** { *; }
-keep class dev.fluttercommunity.workmanager.** { *; }

# --- Notifications ---
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver { *; }
-keep class com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver { *; }
-keep class com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver { *; }
-keepclassmembers class com.dexterous.flutterlocalnotifications.** { *; }
-keep class java.time.** { *; }
-keep class j$.time.** { *; }

# --- Keep annotations (important for reflection) ---
-keepattributes *Annotation*
-keepattributes Signature

# --- Optional: if using JSON serialization (like Gson) ---
# -keep class com.google.gson.** { *; }

# --- Play Core (Deferred Components) ---
-dontwarn com.google.android.play.core.**

# --- Apache / XML ---
-dontwarn javax.xml.stream.**
-dontwarn org.apache.tika.**

# --- God-Tier Features (Widgets, Icons, Alarms) ---
-keep class dev.fluttercommunity.plus.androidalarmmanager.** { *; }
-keep class es.antonborri.home_widget.** { *; }
-keep class com.solusibejo.flutter_dynamic_icon_plus.** { *; }
-keep class com.dsnippets.sound_mode.** { *; }
-keep class com.kurenai7968.volume_controller.** { *; }