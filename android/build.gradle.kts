allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

gradle.beforeProject(object : org.gradle.api.Action<org.gradle.api.Project> {
    override fun execute(project: org.gradle.api.Project) {
        project.afterEvaluate(object : org.gradle.api.Action<org.gradle.api.Project> {
            override fun execute(evaluatedProject: org.gradle.api.Project) {
                if (evaluatedProject.plugins.hasPlugin("com.android.library")) {
                    evaluatedProject.extensions.configure(
                        com.android.build.api.dsl.LibraryExtension::class.java,
                        object : org.gradle.api.Action<com.android.build.api.dsl.LibraryExtension> {
                            override fun execute(libraryExtension: com.android.build.api.dsl.LibraryExtension) {
                                libraryExtension.compileSdk = 36
                            }
                        },
                    )
                }
            }
        })
    }
})

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
