pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.1.0" apply false
    id("com.android.asset-pack") version "9.1.0" apply false
    // Select the compiler version for AGP's built-in Kotlin without applying KGP.
    id("org.jetbrains.kotlin.android") version "2.4.0" apply false
}

include(":app")

include(":geo_seed")
include(":geo_locale_tr")
include(":geo_locale_de")
include(":geo_locale_fr")
include(":geo_locale_es")
include(":geo_locale_it")
include(":geo_locale_ru")
include(":geo_locale_ja")
include(":geo_locale_zh")
include(":geo_locale_ko")
include(":geo_locale_pt")
include(":cjk_font_ja")
include(":cjk_font_ko")
include(":cjk_font_zh")
