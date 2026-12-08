import java.util.Properties
import org.gradle.api.file.DuplicatesStrategy
import org.gradle.api.file.DirectoryProperty
import org.gradle.api.tasks.compile.JavaCompile
import org.gradle.api.tasks.Sync
import org.gradle.api.tasks.OutputDirectory

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseBuildRequested = gradle.startParameter.taskNames.any {
    it.contains("release", ignoreCase = true)
}
val standaloneGeoBuild =
    providers.gradleProperty("standaloneGeo").orNull?.toBoolean() == true
val localReleaseBuild =
    providers.gradleProperty("localRelease").orNull?.toBoolean() == true
val splitInstallTestBuild =
    providers.gradleProperty("splitInstallTest").orNull?.toBoolean() == true
val demoCountrySuffix = providers.gradleProperty("demoCountrySuffix").orNull
val standaloneGeoSeedSourceDir =
    rootProject.file("geo_seed/src/main/assets")
val standaloneGeoLocaleSourceDirs = listOf(
    "geo_locale_tr",
    "geo_locale_de",
    "geo_locale_fr",
    "geo_locale_es",
    "geo_locale_it",
    "geo_locale_ru",
    "geo_locale_ja",
    "geo_locale_zh",
    "geo_locale_ko",
    "geo_locale_pt",
).map { rootProject.file("$it/src/main/assets") }
val standaloneCjkFontSourceDirs = listOf("ja", "ko", "zh").map { locale ->
    rootProject.file("cjk_font_$locale/src/main/assets")
}

abstract class StageStandaloneGeoAssets : Sync() {
    @get:OutputDirectory
    abstract val outputDirectory: DirectoryProperty
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use(keystoreProperties::load)
}
val hasReleaseKeystore =
    keystorePropertiesFile.exists() &&
    !keystoreProperties.getProperty("storeFile").isNullOrBlank() &&
    !keystoreProperties.getProperty("storePassword").isNullOrBlank() &&
    !keystoreProperties.getProperty("keyAlias").isNullOrBlank() &&
    !keystoreProperties.getProperty("keyPassword").isNullOrBlank()

if (releaseBuildRequested && !hasReleaseKeystore && !localReleaseBuild) {
    throw GradleException(
        "Release signing is required. Configure android/key.properties before building release.",
    )
}

android {
    namespace = "com.travelarchive.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        buildConfig = true
        resValues = true
    }


    compileOptions {
        // flutter_local_notifications schedules local reminders through Java
        // time APIs on Android. This is required by the plugin for reliable
        // backward-compatible zoned schedules; it does not add networking.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // The store build uses this application ID. Debug builds add a suffix.
        applicationId = "com.travelarchive.app"
        buildConfigField("boolean", "BUNDLED_CJK_PDF_FONTS", standaloneGeoBuild.toString())
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (hasReleaseKeystore) {
                storeFile = rootProject.file(
                    keystoreProperties.getProperty("storeFile"),
                )
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        debug {
            applicationIdSuffix = ".debug"
            buildConfigField("boolean", "BUNDLED_CJK_PDF_FONTS", "true")
            resValue("string", "app_name", "Travel Archive (Debug)")
            signingConfig = signingConfigs.getByName("debug")
        }
        maybeCreate("profile").apply {
            applicationIdSuffix = ".profile"
            isDebuggable = true
            resValue("string", "app_name", "Travel Archive (Profile)")
            signingConfig = signingConfigs.getByName("debug")
        }
        release {
            if (localReleaseBuild) {
                applicationIdSuffix = ".localrelease${demoCountrySuffix?.let { "." + it } ?: ""}"
                resValue("string", "app_name", "Travel Archive (Local Release)")
                signingConfig = signingConfigs.getByName("debug")
            } else if (splitInstallTestBuild) {
                applicationIdSuffix = ".split"
                resValue("string", "app_name", "Travel Archive (Split)")
                signingConfig = signingConfigs.getByName("release")
            } else {
                resValue("string", "app_name", "Travel Archive")
                signingConfig = signingConfigs.getByName("release")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }

    assetPacks += listOf(
        ":geo_seed",
        ":geo_locale_tr",
        ":geo_locale_de",
        ":geo_locale_fr",
        ":geo_locale_es",
        ":geo_locale_it",
        ":geo_locale_ru",
        ":geo_locale_ja",
        ":geo_locale_zh",
        ":geo_locale_ko",
        ":geo_locale_pt",
        ":cjk_font_ja",
        ":cjk_font_ko",
        ":cjk_font_zh",
    )
}

// Debug and standalone APKs carry catalog data and PDF fonts in the base APK.
// Store bundles use Play asset delivery for those resources.
// Register generated assets through AGP's Variant API so both the output
// directory and its producing task are wired without legacy SourceSet Providers.
androidComponents {
    onVariants(selector().all()) { variant ->
        if (variant.buildType == "debug" || standaloneGeoBuild) {
            val stageAssets = tasks.register<StageStandaloneGeoAssets>(
                "prepare${variant.name.replaceFirstChar { it.uppercaseChar() }}StandaloneGeoAssets",
            ) {
                outputDirectory.set(
                    layout.buildDirectory.dir("generated/standaloneGeo/${variant.name}/assets"),
                )
                from(standaloneGeoSeedSourceDir) {
                    exclude("geo_locale_tr.db")
                    include(
                        "geo_core.db",
                        "geo_locale_en.db",
                        "geo_seed_manifest.json",
                    )
                }
                from(standaloneGeoLocaleSourceDirs)
                from(standaloneCjkFontSourceDirs) {
                    into("cjk_fonts")
                }
                include(
                    "*.db",
                    "*_manifest.json",
                    "noto-sans-*-variable.ttf",
                    "cjk_fonts/noto-sans-*-variable.ttf",
                )
                duplicatesStrategy = DuplicatesStrategy.FAIL
                into(outputDirectory)
            }
            variant.sources.assets?.addGeneratedSourceDirectory(stageAssets) {
                it.outputDirectory
            }
        }
    }
}

dependencies {
    constraints {
        // Flutter integration_test brings these libraries into debug builds.
        // Keep its Android runner on versions with published security fixes.
        add("debugImplementation", "com.google.guava:guava:33.5.0-android")
        add("debugImplementation", "junit:junit:4.13.2")
    }
    testImplementation("junit:junit:4.13.2")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("com.google.android.play:asset-delivery:2.3.0")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

// `integration_test` is a dev dependency. Flutter can nevertheless generate
// its registration block in the Java registrant after `pub get`.
// Transform only the release compiler input into build/, never the source
// file, so a production artifact cannot reference the dev-only plugin.
val generatedPluginRegistrant = rootProject.file(
    "app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java",
)
val filteredReleasePluginRegistrant = layout.buildDirectory.file(
    "generated/patch6/release/io/flutter/plugins/GeneratedPluginRegistrant.java",
)
val integrationTestRegistration = Regex(
    """(?s)\s*try \{\s*flutterEngine\.getPlugins\(\)\.add\(new dev\.flutter\.plugins\.integration_test\.IntegrationTestPlugin\(\)\);\s*\} catch \(Exception e\) \{\s*Log\.e\(TAG, "Error registering plugin integration_test, dev\.flutter\.plugins\.integration_test\.IntegrationTestPlugin", e\);\s*\}""",
)
val prepareReleasePluginRegistrant by tasks.registering {
    inputs.file(generatedPluginRegistrant)
    outputs.file(filteredReleasePluginRegistrant)
    doLast {
        val source = generatedPluginRegistrant.readText()
        val filtered = source.replace(integrationTestRegistration, "\n")
        val output = filteredReleasePluginRegistrant.get().asFile
        output.parentFile.mkdirs()
        output.writeText(filtered)
    }
}

tasks.withType<JavaCompile>()
    .matching { it.name == "compileReleaseJavaWithJavac" }
    .configureEach {
        dependsOn(prepareReleasePluginRegistrant)
        doFirst {
            val releaseRegistrant = filteredReleasePluginRegistrant.get().asFile
            val releaseSources = source.filter { file ->
                file.canonicalFile != generatedPluginRegistrant.canonicalFile
            }
            setSource(files(releaseSources, releaseRegistrant))
        }
    }


val verifyVNextAssetPacks by tasks.registering {
    group = "verification"
    description = "Fails release builds when finalized VNext geographic DBs are missing."
    doLast {
        val required = linkedMapOf(
            "geo_seed/src/main/assets/geo_core.db" to "geo_core.db",
            "geo_seed/src/main/assets/geo_locale_en.db" to "geo_locale_en.db",
            "geo_seed/src/main/assets/geo_seed_manifest.json" to "geo_seed_manifest.json",
            "geo_locale_tr/src/main/assets/geo_locale_tr.db" to "geo_locale_tr.db",
            "geo_locale_tr/src/main/assets/geo_locale_tr_manifest.json" to "geo_locale_tr_manifest.json",
            "geo_locale_de/src/main/assets/geo_locale_de.db" to "geo_locale_de.db",
            "geo_locale_de/src/main/assets/geo_locale_de_manifest.json" to "geo_locale_de_manifest.json",
            "geo_locale_fr/src/main/assets/geo_locale_fr.db" to "geo_locale_fr.db",
            "geo_locale_fr/src/main/assets/geo_locale_fr_manifest.json" to "geo_locale_fr_manifest.json",
            "geo_locale_es/src/main/assets/geo_locale_es.db" to "geo_locale_es.db",
            "geo_locale_es/src/main/assets/geo_locale_es_manifest.json" to "geo_locale_es_manifest.json",
            "geo_locale_it/src/main/assets/geo_locale_it.db" to "geo_locale_it.db",
            "geo_locale_it/src/main/assets/geo_locale_it_manifest.json" to "geo_locale_it_manifest.json",
            "geo_locale_ru/src/main/assets/geo_locale_ru.db" to "geo_locale_ru.db",
            "geo_locale_ru/src/main/assets/geo_locale_ru_manifest.json" to "geo_locale_ru_manifest.json",
            "geo_locale_ja/src/main/assets/geo_locale_ja.db" to "geo_locale_ja.db",
            "geo_locale_ja/src/main/assets/geo_locale_ja_manifest.json" to "geo_locale_ja_manifest.json",
            "geo_locale_zh/src/main/assets/geo_locale_zh.db" to "geo_locale_zh.db",
            "geo_locale_zh/src/main/assets/geo_locale_zh_manifest.json" to "geo_locale_zh_manifest.json",
            "geo_locale_ko/src/main/assets/geo_locale_ko.db" to "geo_locale_ko.db",
            "geo_locale_ko/src/main/assets/geo_locale_ko_manifest.json" to "geo_locale_ko_manifest.json",
            "geo_locale_pt/src/main/assets/geo_locale_pt.db" to "geo_locale_pt.db",
            "geo_locale_pt/src/main/assets/geo_locale_pt_manifest.json" to "geo_locale_pt_manifest.json",
            "cjk_font_ja/src/main/assets/noto-sans-jp-variable.ttf" to "Japanese CJK PDF font",
            "cjk_font_ko/src/main/assets/noto-sans-kr-variable.ttf" to "Korean CJK PDF font",
            "cjk_font_zh/src/main/assets/noto-sans-sc-variable.ttf" to "Simplified Chinese CJK PDF font",
        )
        val missing = required.keys.filter { !rootProject.file(it).isFile }
        if (missing.isNotEmpty()) {
            throw GradleException(
                "Final VNext catalog output is missing: ${missing.joinToString()}. " +
                    "Run the geographic producer/QA pipeline before building a release bundle.",
            )
        }
    }
}

if (releaseBuildRequested) {
    tasks.matching { it.name.startsWith("pre") && it.name.contains("Release") }
        .configureEach { dependsOn(verifyVNextAssetPacks) }
}
