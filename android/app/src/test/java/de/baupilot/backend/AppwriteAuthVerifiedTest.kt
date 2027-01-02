package de.baupilot.backend

import android.content.Context
import android.os.Looper
import com.sun.net.httpserver.HttpServer
import io.appwrite.Client
import java.net.InetSocketAddress
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.async
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf

/** docs/willkommen-und-bestaetigung.md WB-3: `emailVerified()` reads `GET /account` `emailVerification`. */
@RunWith(RobolectricTestRunner::class)
class AppwriteAuthVerifiedTest {
    private lateinit var server: HttpServer
    private lateinit var auth: AppwriteAuth
    private var status = 200
    private var verified = false

    @Before
    fun setUp() {
        server = HttpServer.create(InetSocketAddress("127.0.0.1", 0), 0)
        server.createContext("/") { ex ->
            val body = if (status == 200) user(verified) else """{"message":"m","code":$status,"type":"general_unauthorized_scope","version":"1"}"""
            val bytes = body.toByteArray()
            ex.responseHeaders.add("Content-Type", "application/json")
            ex.sendResponseHeaders(status, bytes.size.toLong())
            ex.responseBody.use { it.write(bytes) }
        }
        server.start()
        val app = RuntimeEnvironment.getApplication()
        val client = Client(app).setEndpoint("http://127.0.0.1:${server.address.port}/v1").setProject("proj")
        auth = AppwriteAuth(client, app.getSharedPreferences("verified-test", Context.MODE_PRIVATE))
    }

    @After
    fun tearDown() {
        server.stop(0)
    }

    private fun user(verified: Boolean) =
        """{"${'$'}id":"u1","${'$'}createdAt":"t","${'$'}updatedAt":"t","name":"N","registration":"t","status":true,"labels":[],
          |"passwordUpdate":"t","email":"a@b.de","phone":"","emailVerification":$verified,"phoneVerification":false,"mfa":false,
          |"prefs":{},"targets":[],"accessedAt":"t"}""".trimMargin().replace("\n", "")

    private fun read(): Boolean? {
        val job = CoroutineScope(Dispatchers.IO).async { auth.emailVerified() }
        val deadline = System.currentTimeMillis() + 10_000
        while (!job.isCompleted && System.currentTimeMillis() < deadline) {
            shadowOf(Looper.getMainLooper()).idle()
            Thread.sleep(5)
        }
        assertTrue("call did not finish", job.isCompleted)
        return runBlocking { job.await() }
    }

    @Test
    fun theAccountSaysWhetherTheAddressIsConfirmed() {
        verified = false
        assertEquals(false, read())
        verified = true
        assertEquals(true, read())
    }

    @Test
    fun anErrorOrNoServerIsUnknown() {
        status = 401
        assertNull(read())
        server.stop(0)
        assertNull(read())
    }

    @Test
    fun aGatewayWithoutBackendDoesNotKnow() = runBlocking {
        assertNull(RefusingAuthForVerified.emailVerified())
    }

    private object RefusingAuthForVerified : AuthGateway {
        override val cachedUserId: String? = null
        override val cachedRole: String? = null
        override suspend fun logIn(email: String, password: String): LoginResult = LoginResult.Refused(LoginRefusal.NotConfigured)
        override suspend fun logOut() = Unit
        override fun clearCachedUser() = Unit
    }
}
