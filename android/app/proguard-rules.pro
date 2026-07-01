# ML Kit registrars are discovered and instantiated through reflection.
# mobile_scanner 7.2.0 only keeps com.google.mlkit.* (one package level),
# which does not preserve constructors in nested packages under R8/AGP 9.
-keep class com.google.mlkit.** { *; }
