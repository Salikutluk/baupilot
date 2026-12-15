// CI only (passed with --init-script in .github/workflows/ci.yml). Maven Central (repo.maven.apache.org)
// answers bursts from one IP with HTTP 429, and the k3s runners start with an empty Gradle cache whenever
// the GitHub cache restore fails. Resolve Central artifacts through Google's mirror of Central instead.
val centralMirror = "https://maven-central.storage-download.googleapis.com/maven2/"

fun RepositoryHandler.useCentralMirror() =
    withType(MavenArtifactRepository::class.java).configureEach {
        if (url.host == "repo.maven.apache.org" || url.host == "repo1.maven.org") setUrl(centralMirror)
    }

beforeSettings {
    pluginManagement.repositories.useCentralMirror()
    dependencyResolutionManagement.repositories.useCentralMirror()
}
