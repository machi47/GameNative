pluginManagement {
    // Resolve Hilt directly from its published Maven Central implementation.
    // The version still comes from the existing version catalog.
    resolutionStrategy {
        eachPlugin {
            if (requested.id.id == "com.google.dagger.hilt.android") {
                val version = requireNotNull(requested.version) { "Hilt plugin version is required" }
                useModule("com.google.dagger:hilt-android-gradle-plugin:$version")
            }
        }
    }
    repositories {
        google {
            content {
                includeGroupByRegex("com\\.android.*")
                includeGroupByRegex("com\\.google.*")
                includeGroupByRegex("androidx.*")
                // Dagger/Hilt is published on Maven Central, not Google Maven.
                excludeGroup("com.google.dagger")
                excludeGroup("com.google.dagger.hilt.android")
            }
        }
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
        maven { url = uri("https://central.sonatype.com/repository/maven-snapshots/") } // JavaSteam
    }
}

rootProject.name = "gamenative"
include(":app")
include(":ubuntufs")
include(":iq80-leveldb") // leveldb fork, upstream/ submodule; see iq80-leveldb/NOTICE.md
include(":snappy-java") // snappy-java fork, upstream/ submodule; see snappy-java/NOTICE.md
