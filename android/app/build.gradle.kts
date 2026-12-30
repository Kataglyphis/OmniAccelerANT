@file:Suppress("DEPRECATION", "DEPRECATION_ERROR")

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android Gradle plugin.
    id("dev.flutter.flutter-gradle-plugin")
}

// The release key's place and passwords; docs/source/platforms.md § The APK's signing key.
val releaseKeystore: String? = System.getenv("OMNI_ANDROID_KEYSTORE")?.takeIf { it.isNotBlank() }

fun signingValue(name: String): String =
    System.getenv(name)?.takeIf { it.isNotBlank() }
        ?: throw GradleException("OMNI_ANDROID_KEYSTORE names a release key, but $name is empty")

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
        // Android 14: the image builds ONNX Runtime and GenAI for API 34, and Android 12 and older lack its backtrace().
        minSdk = 34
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

    signingConfigs {
        if (releaseKeystore != null) {
            create("release") {
                storeFile = file(releaseKeystore)
                storePassword = signingValue("OMNI_ANDROID_KEYSTORE_PASSWORD")
                keyAlias = signingValue("OMNI_ANDROID_KEY_ALIAS")
                keyPassword = signingValue("OMNI_ANDROID_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            // Without the release key a debug key signs, so a developer and a branch's lane still build.
            signingConfig = signingConfigs.getByName(if (releaseKeystore != null) "release" else "debug")
        }
    }
}

flutter {
    source = "../.."
}

// The image's ONNX Runtime for Android beside the Rust core, so the Live page detects on XNNPACK (TP-W5.3), and its
// GenAI when the image has it, so the Assistant decodes on the device (TP-W2.4).
val ortRootAndroid: String? = System.getenv("ONNXRUNTIME_ROOT_ANDROID")
val ortJniDir = layout.buildDirectory.dir("ort-jni").get().asFile
if (ortRootAndroid != null && file("$ortRootAndroid/lib/libonnxruntime.so").exists()) {
    val abi = rootProject.extra["kataglyphisAbi"] as String
    val stageOrtJni = tasks.register<Copy>("stageOrtJni") {
        from("$ortRootAndroid/lib") { include("libonnxruntime.so", "libonnxruntime-genai.so") }
        into(ortJniDir.resolve(abi))
    }
    android.sourceSets.getByName("main").jniLibs.srcDir(ortJniDir)
    tasks.named("preBuild") { dependsOn(stageOrtJni) }
    if (!file("$ortRootAndroid/lib/libonnxruntime-genai.so").exists()) {
        logger.warn("ONNXRUNTIME_ROOT_ANDROID has no libonnxruntime-genai.so (an image before LAI-H6): the APK runs text through an endpoint only")
    }
} else if (ortRootAndroid != null) {
    logger.warn("ONNXRUNTIME_ROOT_ANDROID has no libonnxruntime.so: the APK detects on tract")
}

// TP-W5.3: lane-android.sh fetches the detector with its LICENSE and NOTICE into build/apk-models/models; the plugin's
// detectorModel copies them out of the assets, since ORT loads a file path.
val apkModels = rootProject.file("../build/apk-models")
if (apkModels.resolve("models").isDirectory) {
    android.sourceSets.getByName("main").assets.srcDir(apkModels)
} else {
    logger.warn("no build/apk-models/models: the APK ships no detector, so its Live page detects nothing")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_21
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
