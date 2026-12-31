
pluginManagement {
    val flutterSdkPath = run {
        val properties = java.util.Properties()

        val localPropertiesFile = file("local.properties")

        require(localPropertiesFile.exists()) {
            "File android/local.properties tidak ditemukan."
        }

        localPropertiesFile.inputStream().use {
            properties.load(it)
        }

        val flutterSdkPath = properties.getProperty("flutter.sdk")

        require(!flutterSdkPath.isNullOrBlank()) {
            "flutter.sdk tidak ditemukan di local.properties"
        }

        flutterSdkPath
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

    // Android Gradle Plugin
    id("com.android.application") version "9.1.1" apply false

    // Kotlin Gradle Plugin
    id("org.jetbrains.kotlin.android") version "2.4.10" apply false
}

include(":app")
