allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Single source of truth for the SDK components the CI image ships
// (/opt/android-sdk is read-only, so anything else makes Gradle try to install
// and fail). Modules read these instead of repeating literals, and the
// subprojects override below covers third-party plugins - AGENTS.md § 4.
extra["kataglyphisCompileSdk"] = 37
extra["kataglyphisBuildTools"] = "37.0.0"
extra["kataglyphisNdk"] = "30.0.16248370"
extra["kataglyphisCmake"] = "4.1.2"
// The one ABI the APK ships: the image's GStreamer and ONNX Runtime prebuilts, and so the native plugin, are arm64-v8a only.
extra["kataglyphisAbi"] = "arm64-v8a"

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
// Must stay above evaluationDependsOn — docs/source/platforms.md § Android SDK components pinned to the image.
subprojects {
    afterEvaluate {
        extensions.findByName("android")?.let { ext ->
            val android = ext as com.android.build.gradle.BaseExtension
            android.compileSdkVersion(rootProject.extra["kataglyphisCompileSdk"] as Int)
            android.buildToolsVersion = rootProject.extra["kataglyphisBuildTools"] as String
            android.ndkVersion = rootProject.extra["kataglyphisNdk"] as String
            // A plugin's CMake build otherwise asks for AGP's default 3.22.1, which the image lacks.
            if (android.externalNativeBuild.cmake.path != null) {
                android.externalNativeBuild.cmake.version = rootProject.extra["kataglyphisCmake"] as String
            }
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
