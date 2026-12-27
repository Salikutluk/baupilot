package de.baupilot.protocol

import kotlinx.serialization.EncodeDefault
import kotlinx.serialization.ExperimentalSerializationApi
import kotlinx.serialization.Serializable

/** Signature strokes in a `w` x `h` space. Each stroke is a flat list `x0, y0, x1, y1, ...`; the origin is top left. */
@Serializable
data class StrokesDto(val w: Double, val h: Double, val strokes: List<List<Double>>)

@Serializable
data class SignatureBlock(
    val role: String,
    val name: String,
    val label: String,
    val strokes: StrokesDto?,
    val signedAt: String?,
)

/** docs/eigene-pruefpunkte.md: an own Prüfpunkt; [photos] are the SHA-256 of its photo files. */
@Serializable
data class OwnPointBlock(val title: String, val result: String, val text: String, val photos: List<String>)

/** docs/ux-review-2-messschritte.md MS-D1: a measured value next to its step, „Gefälle Abwasser · Gefälle jeder Leitung messen“. */
@Serializable
data class MeasurementBlock(val step: String, val value: String)

@OptIn(ExperimentalSerializationApi::class)
@Serializable
data class ProtocolDocument(
    val protocolId: String,
    val projectId: String,
    val address: String,
    val tradeId: String,
    val tradeName: String,
    val title: String,
    val stats: List<String>,
    val defects: List<String>,
    val reservation: String?,
    val signatures: List<SignatureBlock>,
    /** ISO-8601 instant. */
    val createdAt: String,
    /** Europe/Berlin, `dd.MM.yyyy HH:mm`. */
    val createdLocal: String,
    /** Left out of the JSON when empty, so the content hash of a protocol without own points stays as it was. */
    @EncodeDefault(EncodeDefault.Mode.NEVER)
    val ownPoints: List<OwnPointBlock> = emptyList(),
    /** Left out when empty like [ownPoints]: protocols without measured steps keep their content hash. */
    @EncodeDefault(EncodeDefault.Mode.NEVER)
    val measurements: List<MeasurementBlock> = emptyList(),
)
