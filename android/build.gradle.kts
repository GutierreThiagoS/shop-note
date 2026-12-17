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
// Alguns plugins (ex.: file_picker 8.x) ainda compilam com um Android SDK
// antigo (34), mas as dependências deles exigem o SDK 36+. Aqui forçamos
// os plugins (bibliotecas Android) a compilar com pelo menos o SDK 36. Isso não
// muda o targetSdk nem o minSdk do app.
subprojects {
    val forceCompileSdk: Project.() -> Unit = {
        extensions.findByType(com.android.build.api.dsl.LibraryExtension::class.java)
            ?.let { if ((it.compileSdk ?: 0) < 36) it.compileSdk = 36 }
    }
    if (state.executed) forceCompileSdk() else afterEvaluate { forceCompileSdk() }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
