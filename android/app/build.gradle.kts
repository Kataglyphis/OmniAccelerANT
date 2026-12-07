@file:Suppress("DEPRECATION", "DEPRECATION_ERROR")

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android Gradle plugin.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "org.kataglyphis.omniaccelerant"
    // compileSdk, buildToolsVersion and ndkVersion come from the root
    // android/build.gradle.kts - one source of truth for what /opt/android-sdk
    // ships (AGENTS.md § 4).

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_21
        targetCompatibility = JavaVersion.VERSION_21
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "org.kataglyphis.omniaccelerant"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // my native_code_plugin requires minSdkVersion 26.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // Flutter's Gradle plugin has already set all three of its ABIs by now; without this the APK ships two without the plugin.
        ndk {
            abiFilters.clear()
            abiFilters += rootProject.extra["kataglyphisAbi"] as String
        }
    }

    // Extracted, not mapped from the APK: the Rust core finds the chain GenAI beside itself through /proc/self/maps (TP-W2.4).
    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

// The image's ONNX Runtime and GenAI for Android beside the Rust core, so the AI page decodes on the device (TP-W2.4).
val ortRootAndroid: String? = System.getenv("ONNXRUNTIME_ROOT_ANDROID")
val ortJniDir = layout.buildDirectory.dir("ort-jni").get().asFile
if (ortRootAndroid != null && file("$ortRootAndroid/lib/libonnxruntime-genai.so").exists()) {
    val abi = rootProject.extra["kataglyphisAbi"] as String
    val stageOrtJni = tasks.register<Copy>("stageOrtJni") {
        from("$ortRootAndroid/lib") { include("libonnxruntime.so", "libonnxruntime-genai.so") }
        into(ortJniDir.resolve(abi))
    }
    android.sourceSets.getByName("main").jniLibs.srcDir(ortJniDir)
    tasks.named("preBuild") { dependsOn(stageOrtJni) }
} else if (ortRootAndroid != null) {
    logger.warn("ONNXRUNTIME_ROOT_ANDROID has no libonnxruntime-genai.so (an image before LAI-H6): the APK runs text through an endpoint only")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_21
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
