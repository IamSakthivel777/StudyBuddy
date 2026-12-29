# Only Latin text is read; the other scripts are not included.
-dontwarn com.google.mlkit.vision.text.**

# ML Kit finds its parts by name and by reflection. Without these rules the
# release build crashes when it reads a photo; debug builds and tests do not.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_** { *; }
-keep class * implements com.google.firebase.components.ComponentRegistrar { <init>(); }
