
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

// Path relatif terhadap folder android/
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

    ndkVersion = "28.2.13676358"

    defaultConfig {
        applicationId = "com.nurqalbu.nur_qalbu_app"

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
    // LINT
    // ======================================

    lint {
        checkReleaseBuilds = false
        abortOnError = false
    }

    // ======================================
    // SIGNING CONFIGURATION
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
// KOTLIN JVM TARGET 17
// HARUS SAMA DENGAN JAVA TARGET 17
// ==========================================

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

// ==========================================
// CORE LIBRARY DESUGARING DEPENDENCY
// ==========================================

dependencies {
    coreLibraryDesugaring(
        "com.android.tools:desugar_jdk_libs:2.1.4"
    )
}

// ==========================================
// VALIDATE RELEASE SIGNING
// ==========================================

val validateReleaseSigning = tasks.register("validateReleaseSigning") {
    group = "verification"

    description =
        "Validates Nur Qalbu release signing configuration."

    doLast {
        if (!keystorePropertiesFile.isFile) {
            throw GradleException(
                "NUR QALBU: android/key.properties tidak ditemukan!"
            )
        }

        if (
            storePasswordValue.isEmpty() ||
            keyPasswordValue.isEmpty() ||
            keyAliasValue.isEmpty() ||
            storeFilePath.isEmpty()
        ) {
            throw GradleException(
                "NUR QALBU: Konfigurasi signing belum lengkap!"
            )
        }

        if (!releaseKeystore.isFile) {
            throw GradleException(
                "NUR QALBU: Keystore tidak ditemukan: " +
                    releaseKeystore.absolutePath
            )
        }

        if (!hasReleaseSigning) {
            throw GradleException(
                "NUR QALBU: Release signing tidak valid!"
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

// ==========================================
// VALIDATE BEFORE RELEASE BUILD
// ==========================================

tasks.configureEach {
    if (name == "assembleRelease" || name == "bundleRelease") {
        dependsOn(validateReleaseSigning)
    }
}
