import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The release key is made by tools/release/make-key.sh and stays outside the repo.
// Tests name another file with -PreleaseKeyProperties=<path>.
val releaseKeyFile = file(
    providers.gradleProperty("releaseKeyProperties").orNull
        ?: "${System.getProperty("user.home")}/DanaSense-Kunci/key.properties",
)
val releaseKey = Properties().apply {
    if (releaseKeyFile.isFile) releaseKeyFile.inputStream().use { load(it) }
}
val missingReleaseKey = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
    .filter { releaseKey.getProperty(it).isNullOrBlank() }

android {
    namespace = "com.danasense.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    // Shared debug key, committed on purpose so the SHA-1 registered in the
    // Google Cloud "Android" OAuth client is the same on every machine:
    // 45:DB:5D:25:B8:D4:BA:24:6C:2E:25:F8:0D:41:14:CA:B6:26:71:CD
    // Debug only. The release key must never be committed.
    signingConfigs {
        getByName("debug") {
            storeFile = rootProject.file("keystores/debug.keystore")
            storePassword = "android"
            keyAlias = "androiddebugkey"
            keyPassword = "android"
        }
        if (missingReleaseKey.isEmpty()) {
            create("release") {
                storeFile = releaseKeyFile.resolveSibling(releaseKey.getProperty("storeFile"))
                storePassword = releaseKey.getProperty("storePassword")
                keyAlias = releaseKey.getProperty("keyAlias")
                keyPassword = releaseKey.getProperty("keyPassword")
            }
        }
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.danasense.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release")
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

// Without this, a release without a key would be built unsigned.
tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    doFirst {
        if (missingReleaseKey.isNotEmpty()) {
            throw GradleException(
                "Kunci rilis tidak lengkap di $releaseKeyFile " +
                    "(kurang: ${missingReleaseKey.joinToString()}). Lihat docs/RILIS-ANDROID.md.",
            )
        }
    }
}
