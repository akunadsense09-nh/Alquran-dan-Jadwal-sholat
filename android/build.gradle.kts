
pluginManagement {
    val localPropertiesFile = file("local.properties")

    require(localPropertiesFile.exists()) {
        "ERROR: android/local.properties tidak ditemukan. " +
        "Pastikan GitHub Actions membuat file tersebut sebelum Gradle dijalankan."
    }

    val flutterSdkPath = run {
        val properties = java.util.Properties()

        localPropertiesFile.inputStream().use {
            properties.load(it)
        }

        requireNotNull(properties.getProperty("flutter.sdk")) {
            "ERROR: flutter.sdk tidak ditemukan di local.properties"
        }
    }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "9.3.1" apply false
    id("org.jetbrains.kotlin.android") version "2.4.20" apply false
}

include(":app")
