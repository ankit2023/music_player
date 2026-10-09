# Flutter ProGuard Rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }
-dontwarn com.google.android.play.core.**

# WorkManager & Room (required by Google Mobile Ads SDK background components)
-dontwarn androidx.work.impl.**
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class androidx.work.impl.WorkDatabase { *; }
-keep class * extends androidx.room.RoomDatabase {
    <init>();
    *;
}
-keep class * extends androidx.work.InputMerger { *; }
-keep class * extends androidx.work.ListenableWorker {
    public <init>(android.content.Context, androidx.work.WorkerParameters);
}
-keep class androidx.work.** { *; }
-keep class androidx.work.impl.** { *; }

# Google Mobile Ads SDK
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.ads.** { *; }

# Audio Service, Just Audio & MediaCompat
-keep class com.ryanheise.audioservice.** { *; }
-keep class com.ryanheise.just_audio.** { *; }
-keep class androidx.media.** { *; }
-keep class android.support.v4.media.** { *; }

# Keep resource IDs for reflection / getIdentifier
-keepclassmembers class **.R$* {
    public static <fields>;
}

# App Native Code & AppWidgetProvider
-keep class com.music_player.music_player.** { *; }
