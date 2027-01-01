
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
// RELEASE SIGNING PROPERTIES
// File: android/key.properties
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

val keyAliasValue =
    keystoreProperties.getProperty("keyAlias")?.trim().orEmpty()

val keyPasswordValue =
    keystoreProperties.getProperty("keyPassword")?.trim().orEmpty()

val releaseKeystore = if (storeFilePath.isNotEmpty()) {
    rootProject.file(storeFilePath)
} else {
    rootProject.file("app/upload-keystore.jks")
}

val hasReleaseSigning =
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
    ndkVersion = "27.0.12077973"

    defaultConfig {
        applicationId = "com.nurqalbu.nur_qalbu_app"

        // Android 6+ termasuk Android 8 sampai 15
        minSdk = 23

        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // ======================================
    // JAVA 17
    // ======================================

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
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
// VALIDATE RELEASE SIGNING
// Jangan izinkan release tanpa keystore
// ==========================================

val validateReleaseSigning = tasks.register("validateReleaseSigning") {
    group = "verification"

    doLast {
        if (!hasReleaseSigning) {
            throw GradleException(
                """
                NUR QALBU RELEASE SIGNING BELUM SIAP!

                Pastikan file android/key.properties tersedia,
                password dan alias sudah benar,
                serta file keystore sudah tersedia.

                APK dan AAB release tidak boleh dibuat
                tanpa signing key.
                """.trimIndent()
            )
        }

        logger.lifecycle(
            "Nur Qalbu release signing configuration: VALID"
        )
    }
}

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
