import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val signingPropertiesFile = rootProject.file("key.properties")
check(signingPropertiesFile.isFile) {
    "Missing android/key.properties. Release builds require the production signing keystore."
}

val signingProperties = Properties().apply {
    FileInputStream(signingPropertiesFile).use { load(it) }
}

fun requiredSigningProperty(name: String): String =
    signingProperties.getProperty(name)?.takeIf { it.isNotBlank() }
        ?: error("Missing '$name' in android/key.properties")

val releaseStoreFile = rootProject.file(requiredSigningProperty("storeFile"))
check(releaseStoreFile.isFile) {
    "Release keystore not found: ${releaseStoreFile.absolutePath}"
}

android {
    namespace = "com.example.tmdealer_mobile"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.tmdealer_mobile"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 21
        targetSdk = 35
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = requiredSigningProperty("keyAlias")
            keyPassword = requiredSigningProperty("keyPassword")
            storeFile = releaseStoreFile
            storePassword = requiredSigningProperty("storePassword")
            storeType = signingProperties.getProperty("storeType", "PKCS12")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

dependencies {
    // Native SMS User Consent/Retriever APIs; no READ_SMS or RECEIVE_SMS permission is needed.
    implementation("com.google.android.gms:play-services-auth-api-phone:18.2.0")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
