# AdMob'un kullandığı WorkManager, veritabanını Room'un ürettiği
# WorkDatabase_Impl sınıfından yansımayla kurar. R8 bu sınıfın
# kurucusunu silince release sürümü açılışta çöküyordu
# ("Failed to create an instance of androidx.work.impl.WorkDatabase").
-keep class * extends androidx.room.RoomDatabase { <init>(); }
