
import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

// ========================================
// RELEASE SIGNING
// ========================================

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()

if (keystorePropertiesFile.exists()) {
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

val releaseKeystore = rootProject.file("app/$storeFilePath")

val hasReleaseSigning =
    storeFilePath.isNotEmpty() &&
    storePasswordValue.isNotEmpty() &&
    keyAliasValue.isNotEmpty() &&
    keyPasswordValue.isNotEmpty() &&
    releaseKeystore.exists()

// ========================================
// ANDROID
// ========================================

android {
    namespace = "com.nurqalbu.nur_qalbu_app"

    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    defaultConfig {
        applicationId = "com.nurqalbu.nur_qalbu_app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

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

    buildTypes {
        release {
            if (!hasReleaseSigning) {
                throw GradleException(
                    "Signing gagal: periksa android/key.properties dan android/app/upload-keystore.jks"
                )
            }

            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = false
            isShrinkResources = false
        }

        debug {
            isMinifyEnabled = false
        }
    }
}

// ========================================
// KOTLIN
// ========================================

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

// ========================================
// FLUTTER
// ========================================

flutter {
    source = "../.."
}
