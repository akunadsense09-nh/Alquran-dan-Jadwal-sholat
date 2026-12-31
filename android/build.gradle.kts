
import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

// ==========================================
// RELEASE KEYSTORE CONFIGURATION
// ==========================================

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()

if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use {
        keystoreProperties.load(it)
    }
}

// Mendukung nama properti camelCase maupun UPPERCASE.
val releaseKeyAlias =
    keystoreProperties.getProperty("keyAlias")
        ?: keystoreProperties.getProperty("KEY_ALIAS")

val releaseKeyPassword =
    keystoreProperties.getProperty("keyPassword")
        ?: keystoreProperties.getProperty("KEY_PASSWORD")

val releaseStorePassword =
    keystoreProperties.getProperty("storePassword")
        ?: keystoreProperties.getProperty("STORE_PASSWORD")

val releaseStoreFile =
    keystoreProperties.getProperty("storeFile")
        ?: keystoreProperties.getProperty("STORE_FILE")

android {

    namespace = "com.nurqalbu.nur_qalbu_app"

    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    // ======================================
    // JAVA CONFIGURATION
    // ======================================

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    // ======================================
    // DEFAULT APPLICATION CONFIGURATION
    // ======================================

    defaultConfig {
        applicationId = "com.nurqalbu.nur_qalbu_app"

        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion

        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // ======================================
    // RELEASE SIGNING
    // ======================================

    signingConfigs {

        create("release") {

            keyAlias = releaseKeyAlias
            keyPassword = releaseKeyPassword
            storePassword = releaseStorePassword

            if (!releaseStoreFile.isNullOrBlank()) {
                storeFile = rootProject.file(releaseStoreFile)
            }
        }
    }

    // ======================================
    // BUILD TYPES
    // ======================================

    buildTypes {

        getByName("debug") {
            // Debug memakai signing bawaan Android.
        }

        getByName("release") {

            signingConfig = signingConfigs.getByName("release")

            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

// ==========================================
// KOTLIN JVM CONFIGURATION
// ==========================================

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

// ==========================================
// FLUTTER CONFIGURATION
// ==========================================

flutter {
    source = "../.."
}
