
import java.io.FileInputStream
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
    FileInputStream(keystorePropertiesFile).use { input ->
        keystoreProperties.load(input)
    }
}

android {
    namespace = "id.nurqalbu.app"

    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "id.nurqalbu.app"

        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion

        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {

            val aliasValue =
                keystoreProperties.getProperty("keyAlias")

            val keyPasswordValue =
                keystoreProperties.getProperty("keyPassword")

            val storePasswordValue =
                keystoreProperties.getProperty("storePassword")

            val storeFileValue =
                keystoreProperties.getProperty("storeFile")

            require(!aliasValue.isNullOrBlank()) {
                "keyAlias belum diisi di android/key.properties"
            }

            require(!keyPasswordValue.isNullOrBlank()) {
                "keyPassword belum diisi di android/key.properties"
            }

            require(!storePasswordValue.isNullOrBlank()) {
                "storePassword belum diisi di android/key.properties"
            }

            require(!storeFileValue.isNullOrBlank()) {
                "storeFile belum diisi di android/key.properties"
            }

            val releaseKeystore = rootProject.file(storeFileValue)

            require(releaseKeystore.exists()) {
                "File keystore tidak ditemukan: $storeFileValue"
            }

            keyAlias = aliasValue
            keyPassword = keyPasswordValue
            storePassword = storePasswordValue
            storeFile = releaseKeystore
        }
    }

    buildTypes {

        release {
            signingConfig = signingConfigs.getByName("release")

            isMinifyEnabled = false
            isShrinkResources = false
        }

        debug {
            isMinifyEnabled = false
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
