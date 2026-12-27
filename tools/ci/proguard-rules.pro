# WorkManager (pulled in by the Google Mobile Ads SDK) builds its Room database by reflection.
# Without these rules R8 strips the generated class and the app crashes at start-up.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.work.impl.** { *; }
-keep class androidx.room.** { *; }
-dontwarn androidx.work.**
-dontwarn androidx.room.**
