
import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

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
                    "Release signing tidak lengkap. Periksa GitHub Secrets."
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

flutter {
    source = "../.."
}
