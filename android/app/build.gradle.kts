import com.google.firebase.crashlytics.buildtools.gradle.CrashlyticsExtension
import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
}

// Release signing: CI writes android/key.properties after decrypting
// release-keystore.jks.enc (.github/workflows/build-apk.yml). Without it
// (a local build) the release falls back to the debug key.
val keyProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

// A measuring build (--dart-define=MEDIR=true) also notes what holds Android's
// side as the app opens (OpeningWatch.kt).
val measures = (project.findProperty("dart-defines") as String?).orEmpty().split(",")
    .any { it.isNotEmpty() && String(Base64.getDecoder().decode(it)) == "MEDIR=true" }

android {
    namespace = "com.metaworks.constelar"
    // Phone notifications (flutter_local_notifications) build against 37.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        buildConfig = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Scheduled notifications use java.time on older Android too.
        isCoreLibraryDesugaringEnabled = true
    }

    signingConfigs {
        if (keyProperties.isNotEmpty()) {
            create("release") {
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
            }
        }
    }

    defaultConfig {
        applicationId = "com.metaworks.constelar"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        buildConfigField("boolean", "MEDIR", measures.toString())
    }

    buildTypes {
        // Installs next to the released app ("Constelar Dev"), never over it:
        // the two are signed with different keys and keep their own library.
        debug {
            applicationIdSuffix = ".dev"
        }
        // Built as the released one, to measure how smooth it runs.
        maybeCreate("profile").apply {
            applicationIdSuffix = ".dev"
            signingConfig = signingConfigs.getByName("debug")
        }
        release {
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
            // What names Android's own code in the reports: sent only by the
            // builds that are published (.github/workflows/build-apk.yml).
            configure<CrashlyticsExtension> {
                mappingFileUploadEnabled = System.getenv("CRASHLYTICS_SYMBOLS") == "true"
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
