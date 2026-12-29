plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "io.github.nadarallen.quishcheck"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "io.github.nadarallen.quishcheck"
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

    signingConfigs {
        val keystorePath = System.getenv("QC_KEYSTORE_PATH")
        val keystorePassword = System.getenv("QC_KEYSTORE_PASSWORD")
        val keyAlias = System.getenv("QC_KEY_ALIAS")
        val keyPassword = System.getenv("QC_KEY_PASSWORD")
        if (keystorePath.isNullOrEmpty() &&
            (!keystorePassword.isNullOrEmpty() || !keyAlias.isNullOrEmpty() || !keyPassword.isNullOrEmpty())
        ) {
            throw GradleException("Missing required signing environment variable: QC_KEYSTORE_PATH")
        }
        if (!keystorePath.isNullOrEmpty()) {
            if (keystorePassword.isNullOrEmpty()) {
                throw GradleException("Missing required signing environment variable: QC_KEYSTORE_PASSWORD")
            }
            if (keyAlias.isNullOrEmpty()) {
                throw GradleException("Missing required signing environment variable: QC_KEY_ALIAS")
            }
            if (keyPassword.isNullOrEmpty()) {
                throw GradleException("Missing required signing environment variable: QC_KEY_PASSWORD")
            }
            val keystoreFile = file(keystorePath)
            if (!keystoreFile.exists()) {
                throw GradleException("Keystore file not found at QC_KEYSTORE_PATH")
            }
            create("release") {
                storeFile = keystoreFile
                storePassword = keystorePassword
                this.keyAlias = keyAlias
                this.keyPassword = keyPassword
            }
        }
    }

    buildTypes {
        release {
            val hasReleaseSigning = signingConfigs.findByName("release") != null
            signingConfig = if (hasReleaseSigning) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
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
    testImplementation("junit:junit:4.13.2")
}
