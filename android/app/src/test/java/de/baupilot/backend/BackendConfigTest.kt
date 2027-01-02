package de.baupilot.backend

import java.io.File
import java.net.URI
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class BackendConfigTest {
    @Test
    fun endpointIsTheSelfHostedServer() {
        val uri = URI(BackendConfig.ENDPOINT)
        assertEquals("https", uri.scheme)
        assertEquals("api.mybaupilot.app", uri.host)
        assertEquals(BackendConfig.ENDPOINT, BackendConfig("p", null).endpoint)
        // The backend is deployed to the same endpoint.
        val config = File(System.getProperty("baupilot.repoRoot"), "backend/appwrite/appwrite.config.json").readText()
        assertTrue(config.contains("\"endpoint\": \"${BackendConfig.ENDPOINT}\""))
    }

    @Test
    fun blankProjectIdIsUnconfigured() {
        assertFalse(BackendConfig("", null).isConfigured)
        assertFalse(BackendConfig("   ", null).isConfigured)
        assertTrue(BackendConfig("abc", null).isConfigured)
    }

    @Test
    fun verifyPageSitsNextToTheResetPage() {
        assertEquals("https://links.mybaupilot.app/verify/", BackendConfig.verifyUrlFor("https://links.mybaupilot.app/reset/"))
        assertEquals("https://links.mybaupilot.app/verify/", BackendConfig.verifyUrlFor("https://links.mybaupilot.app/reset"))
        assertEquals("", BackendConfig.verifyUrlFor(""))
        assertEquals("", BackendConfig.verifyUrlFor("https://example.com/other/"))
        assertEquals(
            "https://links.mybaupilot.app/verify/",
            BackendConfig("p", null, resetUrl = "https://links.mybaupilot.app/reset/").verifyUrl,
        )
        // The page exists in the deployed sites folder.
        val page = File(System.getProperty("baupilot.repoRoot"), "backend/appwrite/sites/verify/index.html")
        assertTrue("missing $page", page.isFile)
    }

    @Test
    fun noOtherAppwriteEndpointInSources() {
        val main = File(System.getProperty("user.dir"), "src/main")
        assertTrue("src/main missing at $main", main.isDirectory)
        val offenders = main.walkTopDown()
            .filter { it.isFile && it.extension in setOf("kt", "xml", "java") }
            .filter { it.readText().let { text -> "appwrite.io" in text || "api.mybaupilot.app" in text } }
            .map { it.name }
            .toList()
        assertEquals(listOf("BackendConfig.kt"), offenders)
    }
}
