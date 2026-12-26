# The SDK's public API is already covered by the consumer-rules.pro in the AAR and
# by @Keep. Only rules the app itself needs go here.

# The demo app uses no reflection. These are the usual Compose/Kotlin keep rules.
-dontwarn org.jetbrains.annotations.**
-keepattributes *Annotation*, InnerClasses, Signature, Exceptions
