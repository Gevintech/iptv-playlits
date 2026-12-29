# The ads library starts WorkManager, which opens its Room database by name.
# Without this rule the code shrinker removes the database's constructor and
# the release app crashes before the first screen.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
