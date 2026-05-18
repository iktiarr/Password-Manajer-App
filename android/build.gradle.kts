extra.set("compileSdkVersion", 36)
extra.set("minSdkVersion", 23)
extra.set("targetSdkVersion", 36)

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// rootProject.layout.buildDirectory.set(rootProject.layout.projectDirectory.dir("../build"))

// subprojects {
//     val newSubprojectBuildDir = rootProject.layout.buildDirectory.dir(project.name)
//     project.layout.buildDirectory.set(newSubprojectBuildDir)
// }

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

