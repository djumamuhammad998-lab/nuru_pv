plugins {
    id("com.android.application")
    // Le plugin Flutter doit être appliqué après le plugin Android.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.nuru_pv"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.example.nuru_pv"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // Signature avec la clé debug (comme avant, pour que les mises à jour s'installent)
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}