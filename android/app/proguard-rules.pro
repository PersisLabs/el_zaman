# ═══════════════════════════════════════════════════════════════════
# Aturan R8 untuk build release.
# ═══════════════════════════════════════════════════════════════════

# ── flutter_local_notifications ────────────────────────────────────
# Plugin menyimpan jadwal notifikasi sebagai JSON lewat Gson. Tanpa aturan
# ini R8 membuang signature generik TypeToken & mengacak field model,
# sehingga setiap penjadwalan gagal dengan "Missing type parameter".
-keep class com.dexterous.** { *; }

# ── Gson (dari google/gson examples/android-proguard-example) ──────
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod, InnerClasses
-dontwarn sun.misc.**
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory
-keep class * implements com.google.gson.JsonSerializer
-keep class * implements com.google.gson.JsonDeserializer
-keepclassmembers,allowobfuscation class * {
  @com.google.gson.annotations.SerializedName <fields>;
}
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken
