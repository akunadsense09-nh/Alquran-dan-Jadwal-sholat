
import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

// ==========================================
// NUR QALBU - ANDROID BUILD CONFIGURATION
// ==========================================

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

// ==========================================
// LOAD RELEASE SIGNING
// ==========================================

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()

if (keystorePropertiesFile.isFile) {
    keystorePropertiesFile.inputStream().use { input ->
        keystoreProperties.load(input)
    }
}

val storeFilePath =
    keystoreProperties.getProperty("storeFile")?.trim().orEmpty()

val storePasswordValue =
    keystoreProperties.getProperty("storePassword")?.trim().orEmpty()

val keyAliasValue =
    keystoreProperties.getProperty("keyAlias")?.trim().orEmpty()

val keyPasswordValue =
    keystoreProperties.getProperty("keyPassword")?.trim().orEmpty()

// ==========================================
// KEYSTORE FILE
// ==========================================

val releaseKeystore =
    if (storeFilePath.isNotEmpty()) {
        file(storeFilePath)
    } else {
        file("upload-keystore.jks")
    }

val hasReleaseSigning =
    storeFilePath.isNotEmpty() &&
    storePasswordValue.isNotEmpty() &&
    keyAliasValue.isNotEmpty() &&
    keyPasswordValue.isNotEmpty() &&
    releaseKeystore.isFile

// ==========================================
// ANDROID CONFIGURATION
// ==========================================

android {

    namespace = "com.nurqalbu.nur_qalbu_app"

    compileSdk = flutter.compileSdkVersion

    // Android NDK required by Flutter plugins
    ndkVersion = "27.0.12077973"

    defaultConfig {

        applicationId = "com.nurqalbu.nur_qalbu_app"

        // Minimum Android SDK 23
        minSdk = 23

        targetSdk = flutter.targetSdkVersion

        versionCode = flutter.versionCode

        versionName = flutter.versionName
    }

    // ======================================
    // JAVA 17 + CORE LIBRARY DESUGARING
    // ======================================

    compileOptions {

        sourceCompatibility = JavaVersion.VERSION_17

        targetCompatibility = JavaVersion.VERSION_17

        isCoreLibraryDesugaringEnabled = true
    }

    // ======================================
    // RELEASE SIGNING
    // ======================================

    signingConfigs {

        if (hasReleaseSigning) {

            create("release") {

                storeFile = releaseKeystore

                storePassword = storePasswordValue

                keyAlias = keyAliasValue

                keyPassword = keyPasswordValue
            }
        }
    }

    // ======================================
    // BUILD TYPES
    // ======================================

    buildTypes {

        release {

            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }

            isMinifyEnabled = false

            isShrinkResources = false
        }

        debug {

            isMinifyEnabled = false
        }
    }
}

// ==========================================
// KOTLIN JVM 17
// ==========================================

kotlin {

    compilerOptions {

        jvmTarget.set(JvmTarget.JVM_17)
    }
}

// ==========================================
// CORE LIBRARY DESUGARING
// REQUIRED BY FLUTTER NOTIFICATIONS
// ==========================================

dependencies {

    coreLibraryDesugaring(
        "com.android.tools:desugar_jdk_libs:2.1.4"
    )
}

// ==========================================
// FLUTTER CONFIGURATION
// ==========================================

flutter {

    source = "../.."
}
