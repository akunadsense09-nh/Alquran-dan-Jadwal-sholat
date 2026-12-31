
import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()

if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use {
        keystoreProperties.load(it)
    }
}

val releaseKeyAlias =
    keystoreProperties.getProperty("keyAlias")

val releaseKeyPassword =
    keystoreProperties.getProperty("keyPassword")

val releaseStorePassword =
    keystoreProperties.getProperty("storePassword")

val releaseStoreFile =
    keystoreProperties.getProperty("storeFile")

android {
    namespace = "com.nurqalbu.nur_qalbu_app"

    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.nurqalbu.nur_qalbu_app"

        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion

        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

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

    buildTypes {
        getByName("debug") {
        }

        getByName("release") {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

flutter {
    source = "../.."
}
