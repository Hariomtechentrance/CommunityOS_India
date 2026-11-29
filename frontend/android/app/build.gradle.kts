import java.util.Properties

plugins {
    id("com.android.application")
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(keystorePropertiesFile.inputStream())
}

android {
    namespace = "com.communityos.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.communityos.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                // Falls back to debug signing only when key.properties is missing
                // (e.g. a fresh checkout before running the keystore setup step).
                signingConfigs.getByName("debug")
            }
            // Was previously off entirely, shipping every release build
            // unobfuscated and unshrunk. proguard-rules.pro keeps the
            // Firebase/WebRTC/Maps/socket.io native bridges this app
            // actually depends on - MUST be verified against a real release
            // build (calling, push notifications, maps, location) before
            // the next Play Store upload, since R8 can break a native
            // plugin bridge silently if a keep rule is missing.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    // The firebase_messaging Flutter plugin keeps its own Firebase Messaging
    // dependency at `implementation` scope, so it isn't visible to our own
    // Kotlin code (CallFirebaseMessagingService extends the plugin's service
    // class, which needs FirebaseMessagingService/RemoteMessage directly).
    // Pinned to the exact version firebase_core's own (module-scoped, not
    // visible here) BoM already resolves elsewhere in the build - an
    // unpinned platform() here previously pulled in a *different* version
    // (25.1.0 vs the working 25.0.1), causing two conflicting copies of
    // firebase-messaging and silently breaking getToken().
    implementation("com.google.firebase:firebase-messaging:25.0.1")
}
