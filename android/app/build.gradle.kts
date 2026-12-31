
import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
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

// Mendukung camelCase dan UPPERCASE.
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

// ==========================================
// ANDROID CONFIGURATION
// ==========================================

android {

    namespace = "com.nurqalbu.nur_qalbu_app"

    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    // ======================================
    // JAVA 17
    // ======================================

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    // ======================================
    // DEFAULT CONFIGURATION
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

            if (!releaseKeyAlias.isNullOrBlank()) {
                keyAlias = releaseKeyAlias
            }

            if (!releaseKeyPassword.isNullOrBlank()) {
                keyPassword = releaseKeyPassword
            }

            if (!releaseStorePassword.isNullOrBlank()) {
                storePassword = releaseStorePassword
            }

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
            // Menggunakan debug signing bawaan Android.
        }

        getByName("release") {

            signingConfig = signingConfigs.getByName("release")

            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

// ==========================================
// BUILT-IN KOTLIN CONFIGURATION
// AGP 9.1.1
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
