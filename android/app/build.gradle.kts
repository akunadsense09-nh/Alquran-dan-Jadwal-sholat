
import java.util.Properties
import org.gradle.api.GradleException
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
// RELEASE SIGNING
// ==========================================

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()

if (keystorePropertiesFile.isFile) {
    keystorePropertiesFile.inputStream().use {
        keystoreProperties.load(it)
    }
}

val storeFilePath =
    keystoreProperties.getProperty("storeFile")?.trim().orEmpty()

val storePasswordValue =
    keystoreProperties.getProperty("storePassword")?.trim().orEmpty()

val keyPasswordValue =
    keystoreProperties.getProperty("keyPassword")?.trim().orEmpty()

val keyAliasValue =
    keystoreProperties.getProperty("keyAlias")?.trim().orEmpty()

// Path relatif dihitung dari folder android/
val releaseKeystore = if (storeFilePath.isNotEmpty()) {
    rootProject.file(storeFilePath)
} else {
    rootProject.file("app/upload-keystore.jks")
}

val hasReleaseSigning =
    keystorePropertiesFile.isFile &&
    storeFilePath.isNotEmpty() &&
    storePasswordValue.isNotEmpty() &&
    keyPasswordValue.isNotEmpty() &&
    keyAliasValue.isNotEmpty() &&
    releaseKeystore.isFile

// ==========================================
// ANDROID CONFIGURATION
// ==========================================

android {
    namespace = "com.nurqalbu.nur_qalbu_app"

    compileSdk = flutter.compileSdkVersion
    ndkVersion = "27.0.12077973"

    defaultConfig {
        applicationId = "com.nurqalbu.nur_qalbu_app"
        minSdk = 23
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // JAVA 17
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    // RELEASE SIGNING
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

    // BUILD TYPES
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
// VALIDATE RELEASE SIGNING
// ==========================================

val validateReleaseSigning = tasks.register("validateReleaseSigning") {
    group = "verification"
    description = "Validates Nur Qalbu release signing configuration."

    doLast {
        if (!keystorePropertiesFile.isFile) {
            throw GradleException(
                "NUR QALBU: android/key.properties tidak ditemukan!"
            )
        }

        if (storePasswordValue.isEmpty() ||
            keyPasswordValue.isEmpty() ||
            keyAliasValue.isEmpty()
        ) {
            throw GradleException(
                "NUR QALBU: Password atau alias signing belum lengkap!"
            )
        }

        if (!releaseKeystore.isFile) {
            throw GradleException(
                "NUR QALBU: Keystore tidak ditemukan: ${releaseKeystore.absolutePath}"
            )
        }

        if (!hasReleaseSigning) {
            throw GradleException(
                "NUR QALBU: Konfigurasi release signing tidak valid!"
            )
        }

        logger.lifecycle(
            "NUR QALBU: RELEASE SIGNING CONFIGURATION VALID"
        )
        logger.lifecycle(
            "Keystore: ${releaseKeystore.absolutePath}"
        )
        logger.lifecycle(
            "Alias: $keyAliasValue"
        )
    }
}

// Pastikan signing divalidasi sebelum build release.
tasks.configureEach {
    if (name == "assembleRelease" || name == "bundleRelease") {
        dependsOn(validateReleaseSigning)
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
// ==========================================

dependencies {
    coreLibraryDesugaring(
        "com.android.tools:desugar_jdk_libs:2.1.4"
    )
}

// ==========================================
// FLUTTER
// ==========================================

flutter {
    source = "../.."
}
