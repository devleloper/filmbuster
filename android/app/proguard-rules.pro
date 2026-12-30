# Preserve Flutter engine and native plugin JNI entrypoints under R8 shrinking.
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class com.alexmercerind.media_kit_video.** { *; }
-keep class com.alexmercerind.mediakitandroidhelper.** { *; }
-dontwarn io.flutter.embedding.**
