plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.gutierre.shopnote"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Exigido pelo plugin flutter_local_notifications (usa APIs do
        // java.time via desugaring para funcionar em versões antigas do
        // Android).
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.gutierre.shopnote"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // Exigido por causa de isCoreLibraryDesugaringEnabled = true acima.
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

flutter {
    source = "../.."
}

// ---------------------------------------------------------------------------
// APK com nome amigável
//
// Depois de cada build, copia o APK para:
//   build/app/outputs/shopnote-apk/app-shop-note-<versão>-<debug|release>.apk
// Ex.: app-shop-note-1-0-0-debug.apk
//
// A versão vem do pubspec.yaml ("version: 1.0.0+1" -> 1-0-0). O APK
// original (app-debug.apk) continua sendo gerado, porque o `flutter run`
// depende do nome padrão.
// ---------------------------------------------------------------------------
afterEvaluate {
    val appName = "app-shop-note"
    val versionName = extensions
        .getByType(com.android.build.api.dsl.ApplicationExtension::class.java)
        .defaultConfig.versionName ?: "0.0.0"
    val version = versionName.replace('.', '-')

    listOf("debug", "release", "profile").forEach { buildType ->
        val taskName = "assemble" + buildType.replaceFirstChar { it.uppercase() }
        tasks.findByName(taskName)?.doLast {
            val outDir = layout.buildDirectory.dir("outputs/shopnote-apk").get().asFile
            outDir.mkdirs()
            val sourceDirs = listOf(
                layout.buildDirectory.dir("outputs/apk/$buildType").get().asFile,
                layout.buildDirectory.dir("outputs/flutter-apk").get().asFile,
            )
            sourceDirs
                .flatMap { dir -> dir.listFiles()?.toList() ?: emptyList() }
                .filter { it.name.endsWith("-$buildType.apk") }
                .forEach { apk ->
                    // "app-arm64-v8a-release.apk" -> "-arm64-v8a" (split por ABI)
                    val abi = apk.name
                        .removePrefix("app")
                        .removeSuffix("-$buildType.apk")
                    val target = File(outDir, "$appName-$version$abi-$buildType.apk")
                    apk.copyTo(target, overwrite = true)
                    println("APK ShopNote: ${target.absolutePath}")
                }
        }
    }
}
