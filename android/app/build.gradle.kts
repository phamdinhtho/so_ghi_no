import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Signing credentials live in `android/key.properties`, which is gitignored —
// the passwords must never enter the repo. See docs/release-checklist.md § A2.
//
// Guarded by `exists()` on purpose: a fresh clone has no `key.properties`, and
// debug builds (`flutter run`, `flutter test`) must still work without it. The
// cost of that convenience is that a MISSING file degrades silently, so
// `buildTypes.release` below fails loudly instead — see the comment there.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.exists()) {
        FileInputStream(keystorePropertiesFile).use { load(it) }
    }
}
val hasReleaseKeystore = keystorePropertiesFile.exists()

// Fail a release build with no keystore — but ONLY a release build.
//
// The check is on `startParameter`, not inside `buildTypes.release { }`, and
// that distinction is the whole fix: a `buildTypes` block runs during Gradle's
// CONFIGURATION phase for every invocation, so throwing in there would break
// `flutter run` and `flutter test` on a fresh clone too — the exact thing the
// `exists()` guard above exists to avoid.
//
// Why fail at all instead of quietly falling back to the debug key: a release
// APK signed with the debug key installs and runs perfectly. It just can never
// be updated by the Play build, whose signature differs. Android refuses the
// upgrade, the user has to uninstall, and uninstalling this app destroys the
// only copy of their ledger (offline-only, `allowBackup="false"`). That failure
// would surface months later, on someone else's phone, as data loss. Better it
// fails here, on this machine, in one second.
if (!hasReleaseKeystore &&
    gradle.startParameter.taskNames.any { it.contains("Release", ignoreCase = true) }
) {
    throw GradleException(
        "Thiếu android/key.properties — không thể build release. " +
            "Xem docs/release-checklist.md § A2. (Debug build vẫn chạy bình thường.)"
    )
}

android {
    namespace = "com.soghino.so_ghi_no"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Required by flutter_local_notifications (BF-RMD-01): it uses
        // java.time, which needs backporting on the older API levels this app
        // still supports. Without this the release build fails outright at
        // :app:checkReleaseAarMetadata — loudly, which is the good case.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.soghino.so_ghi_no"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = keystoreProperties["storeFile"]?.let { file(it) }
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // Left unset when there is no keystore, so configuring a debug
            // build never touches a signing config that doesn't exist. A real
            // release build cannot reach this state — the guard above stopped
            // it before Gradle got here.
            if (hasReleaseKeystore) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

dependencies {
    // The backport itself. Pinned rather than floating: a version bump here
    // changes bytecode on every API level below the desugaring target, and
    // that is not something to inherit silently from a transitive update.
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

flutter {
    source = "../.."
}
