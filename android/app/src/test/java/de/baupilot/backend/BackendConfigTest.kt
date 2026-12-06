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
