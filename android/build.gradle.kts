// Fichier: android/build.gradle.kts (RACINE)

import org.gradle.api.JavaVersion
import org.jetbrains.kotlin.gradle.tasks.KotlinCompile

plugins {
    id("com.android.application") apply false
    id("kotlin-android") apply false
    id("dev.flutter.flutter-gradle-plugin") apply false
}

tasks.register("clean", Delete::class) {
    delete(rootProject.buildDir)
}

// Force Java 21 pour TOUS les sous-projets
subprojects {
    tasks.withType<KotlinCompile>().configureEach {
        kotlinOptions {
            jvmTarget = "21"
        }
    }

    afterEvaluate {
        try {
            val android = project.extensions.getByName("android")
            if (android is com.android.build.api.dsl.CommonExtension<*, *, *, *, *, *>) {
                android.compileOptions {
                    sourceCompatibility = JavaVersion.toVersion("21")
                    targetCompatibility = JavaVersion.toVersion("21")
                }
            }
        } catch (e: Exception) {
            // Ignore les projets non-Android
        }
    }
}