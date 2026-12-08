# Preserve attributes for release debugging and reflection
-keepattributes SourceFile,LineNumberTable,Signature,InnerClasses,EnclosingMethod,*Annotation*
-renamesourcefileattribute SourceFile

# Ignore missing Play Store deferred component classes in R8
-dontwarn com.google.android.play.core.**
-dontwarn io.flutter.embedding.engine.deferredcomponents.**

# Flutter Engine & Plugin Rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.provider.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep MainActivity and channel handlers
-keep class com.travelarchive.app.** { *; }

# Networking and Security
-keep class java.net.** { *; }
-keep class javax.net.ssl.** { *; }
-keep class com.google.android.gms.** { *; }

# SQLite / Native bindings
# Room 2.5.0's consumer rule preserves database classes but not constructors.
# R8 full mode must retain the no-arg constructor used by Room reflection
# when WorkManager initializes its WorkDatabase before Flutter starts.
-keep class * extends androidx.room.RoomDatabase {
    <init>();
}

-keepclassmembers class * {
    native <methods>;
}
