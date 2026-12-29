import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing comes from android/key.properties (git-ignored, see
// key.properties.example). Without it, release artifacts stay unsigned instead
// of falling back to the debug key. Pass -PrequireReleaseSigning=true to fail
// the build when signing is missing.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties =
    Properties().apply {
        if (keystorePropertiesFile.exists()) {
            keystorePropertiesFile.inputStream().use { load(it) }
        }
    }
val hasReleaseKeystore = keystorePropertiesFile.exists()
val requireReleaseSigning =
    (project.findProperty("requireReleaseSigning")?.toString()?.toBoolean() == true) ||
        System.getenv("REQUIRE_RELEASE_SIGNING") == "true"

fun keystoreProperty(name: String): String =
    keystoreProperties.getProperty(name)?.takeIf { it.isNotBlank() }
        ?: throw GradleException("key.properties: missing \"$name\"")

android {
    namespace = "dev.devlet.filmbuster"
    // permission_handler_android 14 requires compileSdk 37 (Flutter 3.47 default is 36).
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "dev.devlet.filmbuster"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperty("keyAlias")
                keyPassword = keystoreProperty("keyPassword")
                storeFile = rootProject.file(keystoreProperty("storeFile"))
                storePassword = keystoreProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig =
                if (hasReleaseKeystore) {
                    signingConfigs.getByName("release")
                } else {
                    null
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

if (!hasReleaseKeystore &&
    gradle.startParameter.taskNames.any { it.contains("release", ignoreCase = true) }
) {
    if (requireReleaseSigning) {
        throw GradleException(
            "android/key.properties is required for signed production release builds " +
                "(see android/key.properties.example).",
        )
    }
    logger.warn(
        "android/key.properties not found: producing unsigned release artifact " +
            "(debug signing fallback is disabled).",
    )
}
