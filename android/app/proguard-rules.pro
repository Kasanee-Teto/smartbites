# ML Kit discovers its component registrars by class name and invokes their
# no-argument constructors reflectively. R8 full mode must retain both.
-keep class com.google.mlkit.**Registrar {
    <init>();
}
