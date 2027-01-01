package de.baupilot.data.local

import android.database.sqlite.SQLiteException
import android.util.Log
import androidx.room.withTransaction
import de.baupilot.app.DefectUrgency
import de.baupilot.app.InspectionStatus
import de.baupilot.app.NotificationKind
import de.baupilot.app.RouteParser
import de.baupilot.capture.CaptureRefusal
import de.baupilot.capture.CaptureRepository
import de.baupilot.capture.CaptureResult
import de.baupilot.capture.DefectDraft
import de.baupilot.capture.DueLabels
import de.baupilot.capture.ExifScrubber
import de.baupilot.capture.FileStore
import de.baupilot.capture.ImportRequest
import de.baupilot.capture.ImportSource
import de.baupilot.capture.LiveStep
import de.baupilot.capture.Preferences
import de.baupilot.capture.PhotoOwner
import de.baupilot.capture.SignOffCapture
import de.baupilot.capture.StepCapture
import de.baupilot.capture.StepKeys
import de.baupilot.capture.StepStatus
import de.baupilot.data.OfferAnalysis
import de.baupilot.data.Money
import de.baupilot.data.DocumentDetails
import de.baupilot.data.BudgetRecord
import de.baupilot.data.CostModel
import de.baupilot.data.ExpenseRecord
import de.baupilot.data.FundingRecord
import de.baupilot.data.Phase
import de.baupilot.data.TradeDetail
import de.baupilot.data.Fact
import de.baupilot.data.ComparisonRow
import de.baupilot.data.Comparison
import de.baupilot.data.Defect
import de.baupilot.data.DocumentCategory
import de.baupilot.data.DocumentCounts
import de.baupilot.data.DocumentItem
import de.baupilot.data.Documents
import de.baupilot.data.FixtureJson
import de.baupilot.data.Firm
import de.baupilot.data.PlatformText
import de.baupilot.data.NotificationGroup
import de.baupilot.data.NotificationItem
import de.baupilot.data.Offer
import de.baupilot.data.OverviewRow
import de.baupilot.data.PhotoRecord
import de.baupilot.data.Project
import de.baupilot.data.RepositoryException
import de.baupilot.data.ResolvedDefects
import de.baupilot.data.Schedule
import de.baupilot.data.StepRecord
import de.baupilot.data.Trade
import de.baupilot.data.TradeWindow
import de.baupilot.schedule.PlanShift
import kotlin.math.max
import kotlin.math.min
import de.baupilot.data.BackendRepository
import de.baupilot.inspection.DeadlineMath
import de.baupilot.protocol.ExportedProtocol
import de.baupilot.protocol.ProtocolHash
import de.baupilot.screens.ScreenCopy
import de.baupilot.sync.FieldMerge
import de.baupilot.sync.RemoteIds
import de.baupilot.sync.StampClock
import de.baupilot.sync.SyncBucket
import de.baupilot.sync.SyncRecord
import de.baupilot.sync.SyncSchema
import de.baupilot.sync.SyncTable
import java.io.File
import java.io.IOException
import java.time.Clock
import java.time.DateTimeException
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.temporal.ChronoUnit
import java.util.Locale
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.map
import kotlinx.serialization.KSerializer
import kotlinx.serialization.SerializationException
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.booleanOrNull
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.longOrNull

/**
 * Room-backed store. Static design content comes from the bundled fixture (D3); records are decoded with
 * the fixture DTO serializers on `fixtureFields` only (I7), and a record that fails to decode is skipped (D26).
 */
class LocalRepository(
    private val db: BaupilotDatabase,
    private val fixtureJson: () -> String,
    private val files: FileStore,
    private val stamps: StampClock,
    private val clock: Clock,
    private val onOutboxChanged: () -> Unit,
) : BackendRepository, CaptureRepository {
    private var cachedSource: FixtureSource? = null
    private val skipped: MutableSet<String> = ConcurrentHashMap.newKeySet()

    /** Number of records the reads currently skip because they fail strict decoding (D26). */
    val skippedRecords: Int get() = skipped.size

    /** Bumped whenever the stored data changes; the UI reloads on a new value. */
    val dataVersion: Flow<Long> =
        db.state().observe(DATA_VERSION_KEY).map { it?.toLongOrNull() ?: 0L }.distinctUntilChanged()

    /**
     * M10 A-P7 (Fatih, 06.12.2026: hide the demo project): with a backend the demo project „Musterweg 12“ is not seeded,
     * so a new user starts on the empty state. Without a backend (debug, tests, snapshots) it stays the demo content.
     */
    var seedsDemoProject: Boolean = true

    /**
     * M10 N1 (M10A-D49): the provisional `fixtures/n1-content.json`, laid over the fixture's inspections by [N1Content];
     * `null` (no file) keeps the fixture alone.
     */
    var n1Json: () -> String? = { null }

    /** `fixtures/project-checklists.json` for the inspections of created projects. */
    var checklistsJson: () -> String? = { null }

    override suspend fun projectChecklists(): String? = checklistsJson()

    private var cachedInspections: Triple<FixtureSource, String?, JsonObject>? = null

    /** Seeds the D3 content from the bundled fixture. Idempotent; see [FixtureSeeder]. */
    suspend fun ensureSeeded() {
        if (!seedsDemoProject) return
        val source = source()
        storage { FixtureSeeder.seed(db, source) }
    }

    /** M10 A-P10: whether there is any project on the device (else the empty state shows). */
    suspend fun hasProject(): Boolean = storage { db.records().projectIds().isNotEmpty() }

    /** M10 A-P10: the bundled fixture as a repository, for the login and empty-state texts while there is no project. */
    fun fixtureRepository(): BackendRepository = de.baupilot.data.MockRepository(fixtureJson())

    /** F1 (R21): the device date in Europe/Berlin; the capture stamps keep the injected [clock] (D4). */
    /**
     * S3 (R25): every record, the outbox, the sync state and every file are deleted, then the bundled fixture is seeded
     * again, as on a new install. The data version moves on, so the UI reloads.
     */
    suspend fun wipe() {
        storage { db.clearAllTables() }
        skipped.clear()
        files.deleteAll()
        ensureSeeded()
        transaction { bumpDataVersion() }
    }

    override suspend fun now(): LocalDate = LocalDate.now(clock.withZone(BERLIN))

    override suspend fun designNow(): LocalDate = try {
        LocalDate.parse(source().fixture.meta.now)
    } catch (e: DateTimeException) {
        throw RepositoryException.Decoding("meta.now")
    }

    /** F2: the decodable step records with the number of photos each owns; an unknown status reads as none. */
    override suspend fun steps(): List<LiveStep> {
        val stepPhotos = decodeRecords(SyncTable.Photos, PhotoRecord.serializer())
            .filter { it.value.ownerTable == SyncTable.Steps.id }
        val photos = stepPhotos.groupingBy { it.value.ownerId }.eachCount()
        // docs/eigene-pruefpunkte.md: the files on this device, for the thumbnails (a pulled photo may have none).
        val projectId = activeProjectId()
        val photoFiles = stepPhotos.groupBy({ it.value.ownerId }) { photoFileOrNull(projectId, it.value.fileId) }
            .mapValues { (_, files) -> files.filterNotNull() }
        return decodeRecords(SyncTable.Steps, StepRecord.serializer()).map { record ->
            val step = record.value
            LiveStep(
                key = step.stepKey,
                tradeId = step.tradeId,
                status = StepStatus.entries.firstOrNull { it.name.lowercase(Locale.ROOT) == step.status },
                capturedOn = try {
                    LocalDate.ofInstant(Instant.parse(step.capturedAt), BERLIN)
                } catch (e: DateTimeException) {
                    null
                },
                photos = photos[record.key.substringAfter('/')] ?: 0,
                values = step.values,
                photoFiles = photoFiles[record.key.substringAfter('/')].orEmpty(),
            )
        }
    }

    /**
     * The decodable project record. A project whose record cannot be decoded, or whose phase names a trade that is
     * missing, falls back to the seeded fixture project (I17: remote data must not blank the app). Its id is always the
     * record id: `projects.id` is a synced column a remote client can rewrite, and the id keys the project's file
     * directory and the protocol documents.
     */
    override suspend fun project(): Project {
        val projectId = activeProjectId()
        val decoded = decodeRecords(SyncTable.Projects, Project.serializer()).firstOrNull()?.value?.copy(id = projectId)
        val fallback = source().fixture.project.copy(id = projectId)
        val project = decoded ?: fallback
        if (!isDemoProject()) return realPhase(project)
        val tradeIds = trades().map { it.id }
        if (project.phase.tradeId in tradeIds) return project
        return if (decoded != null && fallback.phase.tradeId in tradeIds) decoded.copy(phase = fallback.phase) else project
    }

    /**
     * The trades the app can show. A trade that claims a detail the screens cannot lay out (no status label, more facts
     * than icons) is skipped and counted. The trade named by the fixture's phase always exists: when a remote edit
     * deleted or broke it, the fixture's own trade stands in, so the project's phase title never names nothing (I17).
     */
    override suspend fun trades(): List<Trade> {
        val live = decodeRecords(SyncTable.Trades, Trade.serializer()) { record ->
            val detail = record.value.detail
            when {
                detail == null -> null
                record.value.statusLabel == null -> "trade detail without status label"
                detail.facts.size > ScreenCopy.Gewerk.FACT_ICONS.size -> "trade detail with too many facts"
                else -> null
            }
        }.map { it.value }
        if (!isDemoProject()) return realTrades(live.sortedBy { it.phase })
        val phaseTrade = source().fixture.project.phase.tradeId
        if (live.any { it.id == phaseTrade }) return live
        val standIn = source().fixture.trades.firstOrNull { it.id == phaseTrade } ?: return live
        return live + standIn
    }

    override suspend fun schedule(): Schedule =
        source().fixture.schedule.let { if (isDemoProject()) it else it.copy(asks = emptyList()) }

    /**
     * M10 A-P8: the active project is the fixture's demo project „Musterweg 12“. A real (created or synced) project gets
     * none of the fixture's data: no stand-in trade or inspection row, no schedule asks, no comparison, no base counts.
     */
    override suspend fun isDemoProject(): Boolean = activeProjectId() == source().fixture.project.id

    override suspend fun offers(tradeId: String?): List<Offer> {
        val all = if (isDemoProject()) liveOffers() else realOffers()
        return if (tradeId == null) all else all.filter { it.tradeId == tradeId }
    }

    /** The fixture comparison, or `null` when one of its offers is gone or skipped (the Vergleich link then disappears). */
    override suspend fun comparison(tradeId: String): Comparison? {
        if (!isDemoProject()) return realComparison(tradeId)
        val comparison = source().fixture.comparisons.firstOrNull { it.tradeId == tradeId } ?: return null
        val ids = liveOffers().map { it.id }.toSet()
        return comparison.takeIf { c -> c.offerIds.all { it in ids } }
    }

    /** Offers the app can show: an offer without Android meta text is skipped and counted (D26). */
    private suspend fun liveOffers(): List<Offer> =
        decodeRecords(SyncTable.Offers, Offer.serializer()) { record ->
            if (record.value.meta.value == null) "offer without android meta" else null
        }.map { it.value }

    // ---- created projects: the demo's trade details and comparisons, built from the project's own records ----

    /** The offers with their firm (by id, else by name) and the cheapest of at least two priced ones per trade marked. */
    private suspend fun realOffers(): List<Offer> {
        val offers = liveOffers()
        val firms = firms()
        val best = offers.groupBy { it.tradeId }.values.mapNotNull { group -> byPrice(group).takeIf { it.size >= 2 }?.first()?.id }.toSet()
        return offers.map { offer ->
            offer.copy(
                best = offer.id in best,
                firmId = offer.firmId ?: firms.firstOrNull { it.name.equals(offer.firm, ignoreCase = true) }?.id,
            )
        }
    }

    /** The offers with a readable price, cheapest first. */
    private fun byPrice(offers: List<Offer>): List<Offer> =
        offers.mapNotNull { offer -> Money.parse(offer.price)?.let { offer to it } }
            .sortedWith(compareBy({ it.second }, { it.first.id })).map { it.first }

    /** The award state („awarded“, „declined“) per offer id. */
    private suspend fun offerStates(): Map<String, String> =
        decodeRecords(SyncTable.Offers, Offer.serializer()).mapNotNull { record ->
            record.fields["state"].asContent()?.let { record.value.id to it }
        }.toMap()

    override suspend fun awardedFirms(): Map<String, String> {
        if (isDemoProject()) return emptyMap()
        val states = offerStates()
        return liveOffers().filter { states[it.id] == STATE_AWARDED }.associate { it.tradeId to it.firm }
    }

    override suspend fun optionalTrades(): Set<String> =
        decodeRecords(SyncTable.Trades, Trade.serializer()).filter { it.fields["optional"].flag() }.map { it.value.id }.toSet()

    override suspend fun basement(): String =
        decodeRecords(SyncTable.Projects, Project.serializer()).firstOrNull()?.fields?.get("basement").asContent().orEmpty()

    override suspend fun construction(): String =
        if (isDemoProject()) "" else decodeRecords(SyncTable.Projects, Project.serializer()).firstOrNull()?.fields?.get("construction").asContent().orEmpty()

    private fun JsonElement?.flag(): Boolean = (this as? JsonPrimitive)?.takeIf { !it.isString }?.booleanOrNull == true

    /** The trades with a signed inspection. */
    private suspend fun signedTrades(): Set<String> =
        decodeRecords(SyncTable.Inspections, OverviewRow.serializer())
            .filter { it.fields["signedAt"].asContent() != null }.map { it.value.tradeId }.toSet()

    /** The phase is the first trade neither signed off nor done, the progress the share of those (GE: done counts). */
    private suspend fun realPhase(project: Project): Project {
        val signed = signedTrades()
        // docs/haus-fragen.md: optional trades count neither in phase nor in progress.
        val trades = decodeRecords(SyncTable.Trades, Trade.serializer()).filter { !it.fields["optional"].flag() }
            .map { it.value }.sortedBy { it.phase }
        // docs/gewerke-verwalten.md: always from the live trades, so a deleted or added trade moves phase and total.
        if (trades.isEmpty()) return project.copy(phase = Phase(0, 0, "", 0))
        fun finished(trade: Trade) = trade.id in signed || trade.scheduleState == PlanShift.DONE
        val done = trades.count(::finished)
        val current = trades.firstOrNull { !finished(it) } ?: trades.last()
        return project.copy(
            phase = Phase(trades.indexOf(current) + 1, trades.size, current.id, done * 100 / trades.size),
        )
    }

    private suspend fun realTrades(trades: List<Trade>): List<Trade> {
        val offers = realOffers().groupBy { it.tradeId }
        val states = offerStates()
        val signed = signedTrades()
        return trades.map { trade ->
            val own = offers[trade.id].orEmpty()
            val dates = tradeDates(trade.id)
            fun day(iso: String?) = iso?.split("-")?.takeIf { it.size == 3 }?.let { "${it[2]}.${it[1]}.${it[0]}" } ?: "offen"
            trade.copy(
                scheduleState = if (trade.id in signed) PlanShift.DONE else trade.scheduleState,
                statusLabel = when {
                    trade.id in signed -> PlanShift.SIGNED
                    trade.scheduleState == PlanShift.DONE -> "Erledigt"
                    trade.statusLabel != null -> trade.statusLabel
                    own.any { states[it.id] == STATE_AWARDED } -> DocumentDetails.AWARDED
                    byPrice(own).size >= 2 -> "Angebote vergleichen"
                    else -> "Angebote einholen"
                },
                detail = trade.detail ?: TradeDetail(
                    phaseLabel = "Phase ${trade.phase} · ${trade.name}",
                    facts = listOf(
                        Fact("Beginn", day(dates?.start)), Fact("Ende", day(dates?.end)), Fact("Abnahme", day(dates?.acceptance)),
                    ),
                    offersSummary = both(if (own.isEmpty()) "noch keine" else "${own.size} erhalten"),
                ),
            )
        }
    }

    private fun both(text: String) = PlatformText(text, text)

    /** With at least two priced offers: every offer side by side, cheapest first; the owner picks one. */
    private suspend fun realComparison(tradeId: String): Comparison? {
        val priced = byPrice(realOffers().filter { it.tradeId == tradeId })
        if (priced.size < 2) return null
        val (a, b) = priced
        val states = offerStates()
        val prices = priced.map { Money.parse(it.price)!! }
        val difference = prices[1] - prices[0]
        fun state(offer: Offer) = when (states[offer.id]) {
            STATE_AWARDED -> DocumentDetails.AWARDED
            STATE_DECLINED -> "Abgelehnt"
            else -> "Offen"
        }
        fun received(offer: Offer) = offer.meta.value?.substringAfterLast(' ')?.ifEmpty { null } ?: "–"
        fun row(label: String, values: List<String>, strong: Boolean = false) =
            ComparisonRow(label, values[0], values[1], strong, values)
        val note = if (difference.signum() == 0) "Beide Angebote kosten gleich viel." else "${a.firm} ist ${Money.format(difference)} günstiger als ${b.firm}."
        val trade = decodeRecords(SyncTable.Trades, Trade.serializer()).firstOrNull { it.value.id == tradeId }
        val name = trade?.value?.name ?: tradeId
        // The store may hold the JSON column as text or already parsed.
        val ai = trade?.fields?.get("offerComparison")?.let { if (it is JsonPrimitive) it.contentOrNull else it.toString() }
            .let { OfferAnalysis.comparison(it, priced.map { offer -> offer.id }) }
        return Comparison(
            tradeId = tradeId,
            offerIds = priced.map { it.id },
            columns = priced.map { it.firm },
            rows = listOf(
                row("Preis brutto", priced.map { it.price }, strong = true),
                row("Differenz", prices.map { if (it.compareTo(prices[0]) == 0) "–" else "+ " + Money.format(it - prices[0]) }),
            ) + ai?.first.orEmpty().map { row(it.label, it.values) } + listOf(
                row("Eingang", priced.map(::received)),
                row("Status", priced.map(::state)),
            ),
            summary = both(note + ai?.second.orEmpty()),
            hint = both("$name · ${priced.size} Angebote"),
            pending = both("Noch kein Angebot"),
        )
    }

    override suspend fun documents(): Documents {
        val base = source().fixture.documents
        val items = decodeRecords(SyncTable.Documents, DocumentItem.serializer()) { record ->
            val viewer = record.value.viewer
            when {
                record.value.meta.value == null -> "document without android meta"
                record.value.kind !in DOCUMENT_KINDS -> "document of an unknown kind"
                viewer != null && viewer.facts.size < VIEWER_FACTS -> "viewer with fewer than $VIEWER_FACTS facts"
                viewer != null && viewer.subtitle.value == null -> "viewer without android subtitle"
                else -> null
            }
        }
        val demo = isDemoProject()
        // M10 A-P8: a real project counts its own documents, not the fixture's plus imports.
        val imported = items.filter { !demo || it.fields["origin"].asContent() == ORIGIN_IMPORT }.map { it.value.kind }
        fun importedOf(kind: String) = imported.count { it == kind }
        val zero = if (demo) base.counts else DocumentCounts(0, 0, 0, 0, 0, trades().size)
        val counts = DocumentCounts(
            all = zero.all + imported.size,
            offer = zero.offer + importedOf("offer"),
            contract = zero.contract + importedOf("contract"),
            invoice = zero.invoice + importedOf("invoice"),
            plan = zero.plan + importedOf("plan"),
            trades = zero.trades,
        )
        val categories = base.categories.map { category ->
            val sum = when (category.kind) {
                "offer" -> counts.offer
                "contract" -> counts.contract
                "invoice" -> counts.invoice
                "plan" -> counts.plan
                else -> return@map category
            }
            DocumentCategory(category.kind, category.label, sum.toString())
        }
        return Documents(counts, categories, items.map { it.value })
    }

    /** F1: due text and urgency count from today; a defect whose deadline does not parse keeps its stored texts. */
    override suspend fun defects(): List<Defect> {
        val today = now()
        // docs/gewerke-verwalten.md: the defects of a deleted trade stay stored but are hidden until it comes back.
        val gone = deletedTrades().map { it.first }.toSet()
        return decodeRecords(SyncTable.Defects, Defect.serializer()) { record ->
            when {
                record.fields["status"].asContent() == STATUS_RESOLVED -> null
                record.value.trade.value == null -> "defect without android trade"
                !decodes { DefectUrgency.of(record.value.urgency, "defects.urgency") } -> "defect with an unknown urgency"
                else -> null
            }
        }.filter { it.fields["status"].asContent() != STATUS_RESOLVED && it.value.tradeId !in gone }.map { record ->
            val defect = record.value
            val deadline = try {
                LocalDate.parse(defect.deadline)
            } catch (e: DateTimeException) {
                return@map defect
            }
            val days = ChronoUnit.DAYS.between(today, deadline)
            defect.copy(dueLabel = DueLabels.dueLabel(days), urgency = DueLabels.urgency(days))
        }
    }

    /** The fixture's count plus the defects resolved in the app (W4). */
    override suspend fun resolvedDefects(): ResolvedDefects {
        val base = source().fixture.resolvedDefects
        val resolved = storage { db.records().list(SyncTable.Defects.id, activeProjectId()) }.count { row ->
            !row.deleted && Converters.stringToFields(row.fields)["status"].asContent() == STATUS_RESOLVED
        }
        if (!isDemoProject()) return ResolvedDefects(resolved.toString())
        if (resolved == 0) return base
        return base.count.toIntOrNull()?.let { ResolvedDefects((it + resolved).toString()) } ?: base
    }

    /**
     * M10 N6 (A-P6, W4): the defects resolved in the app, newest first: title, „<Gewerk> · <zuständig>“ and the day of
     * „Behoben“ (Europe/Berlin). Records without a parseable `resolvedAt` sort last and show no day.
     */
    suspend fun resolvedDefectRows(): List<Triple<String, String, LocalDate?>> = resolvedDefects(withPhotos = false).map { it.first }

    /**
     * [resolvedDefectRows] with docs/ux-review-2-felder.md FE-8: per row whether it was closed with a photo
     * (`resolvedPhotoId`) and that photo's file on this device (`null` until loaded).
     */
    suspend fun resolvedDefectRowsWithPhotos(): List<Pair<Triple<String, String, LocalDate?>, Pair<Boolean, File?>>> =
        resolvedDefects(withPhotos = true)

    private suspend fun resolvedDefects(withPhotos: Boolean): List<Pair<Triple<String, String, LocalDate?>, Pair<Boolean, File?>>> =
        resolvedDefectEntries().map { entry ->
            Triple(entry.title, entry.meta, entry.resolvedAt?.let { LocalDate.ofInstant(it, BERLIN) }) to
                if (withPhotos) entry.hasPhoto to entry.photo else (false to null)
        }

    /**
     * docs/ux-review-3.md UX3-2: the defects resolved in the app with their trade, newest first (records without a
     * parseable `resolvedAt` last). „Gemeldet am“: the schema has no creation date, so it is the day (Europe/Berlin) of
     * the stamp of the `id` field of a defect created in an app (`origin = app`; the field is written once, when the
     * defect is saved, and synced with its stamp). Fixture defects (stamp ZERO) have none.
     */
    suspend fun resolvedDefectEntries(): List<de.baupilot.protocol.ResolvedEntry> {
        val projectId = activeProjectId()
        val stamps = storage { db.records().list(SyncTable.Defects.id, projectId) }.associate { "${it.tableId}/${it.id}" to it.stamps }
        return decodeRecords(SyncTable.Defects, Defect.serializer())
            .filter { it.fields["status"].asContent() == STATUS_RESOLVED }
            .map { record ->
                val photoId = record.fields["resolvedPhotoId"].asContent()?.takeIf { it.isNotEmpty() }
                val at = try {
                    record.fields["resolvedAt"].asContent()?.let { Instant.parse(it) }
                } catch (e: DateTimeException) {
                    null
                }
                val created = stamps[record.key]?.takeIf { record.fields["origin"].asContent() == ORIGIN_APP }
                    ?.let { Converters.stringToStamps(it)["id"] }
                    ?.takeIf { it != de.baupilot.sync.FieldStamp.ZERO }
                    ?.let { LocalDate.ofInstant(Instant.ofEpochMilli(it.at), BERLIN) }
                val meta = listOfNotNull(record.value.trade.value, record.value.responsible).filter { it.isNotBlank() }.joinToString(" · ")
                de.baupilot.protocol.ResolvedEntry(
                    tradeId = record.value.tradeId,
                    title = record.value.title,
                    meta = meta,
                    reportedOn = created,
                    resolvedAt = at,
                    hasPhoto = photoId != null,
                    photo = photoId?.let { photoFileOrNull(projectId, it) },
                )
            }
            .sortedByDescending { it.resolvedAt }
    }

    /** Firm contacts (M9). */
    suspend fun firms(): List<Firm> = decodeRecords(SyncTable.Firms, Firm.serializer()).map { it.value }

    override suspend fun preferences(): Map<String, Boolean> = storage {
        Preferences.KEYS.mapNotNull { key -> db.state().get(PREF_PREFIX + key)?.toBooleanStrictOrNull()?.let { key to it } }.toMap()
    }

    override suspend fun appearance(): String =
        storage { db.state().get(APPEARANCE_KEY) } ?: de.baupilot.data.APPEARANCE_SYSTEM

    /** M10 A-P3: the appearance chosen under Profil → Design, kept on the device; the screens reload. */
    suspend fun setAppearance(value: String) {
        transaction {
            db.state().put(SyncStateEntity(APPEARANCE_KEY, value))
            bumpDataVersion()
        }
    }

    /** M10 N4: the profile saved on this device (name and phone), or `null` before the first „Sichern“. */
    override suspend fun profile(): de.baupilot.data.SavedProfile? = storage {
        val name = db.state().get(PROFILE_NAME_KEY) ?: return@storage null
        de.baupilot.data.SavedProfile(name, db.state().get(PROFILE_PHONE_KEY).orEmpty())
    }

    override suspend fun avatar(): java.io.File? = files.avatarFile().takeIf { it.isFile }

    /** M10 „Foto ändern“: the screens reload with the new photo. */
    suspend fun bumpAvatar() = transaction { bumpDataVersion() }

    /** M10 N4 „Sichern“ in „Profil bearbeiten“: kept on the device (not synced); the screens reload. */
    suspend fun saveProfile(name: String, phone: String) {
        transaction {
            db.state().put(SyncStateEntity(PROFILE_NAME_KEY, name))
            db.state().put(SyncStateEntity(PROFILE_PHONE_KEY, phone))
            bumpDataVersion()
        }
    }

    /**
     * M10 N9 „Gewerk löschen“: the trade's record of the active project becomes a tombstone and is queued. Its row id is
     * the trade id (fixture) or `<projectId>.<tradeId>` (a created project, M10A-D17). Unknown trade: refused.
     * docs/gewerke-verwalten.md: in a real project the trade of the current phase may go too (the phase is recalculated,
     * [realPhase]) and the following trades move up one phase. The demo keeps its phase trade (the I17 stand-in).
     * Linked records (offers, documents, expenses, inspections, defects) stay stored; „Gewerk hinzufügen“ brings it back.
     */
    suspend fun deleteTrade(tradeId: String): CaptureResult = refusable {
        if (isPhaseTrade(tradeId)) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        val projectId = activeProjectId()
        val real = !isDemoProject()
        val deleted = transaction {
            requireProject(projectId)
            val row = tradeRow(projectId, tradeId) ?: return@transaction false
            val record = Converters.toRecord(row)
            db.records().upsert(Converters.toEntity(FieldMerge.touch(record, emptyMap(), stamps.next(), deleted = true)))
            enqueueUpsert(SyncTable.Trades, row.id, projectId)
            if (real) renumber(projectId, liveTradeRows(projectId).map { it.first })
            bumpDataVersion()
            true
        }
        if (!deleted) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        onOutboxChanged()
        CaptureResult.Ok(tradeId)
    }

    /**
     * M10 N9: the trade of the project's current phase (and the fixture's, which stands in for a missing one, I17) in the
     * demo project. docs/gewerke-verwalten.md: a real project recalculates its phase, so no trade is held back there.
     */
    suspend fun isPhaseTrade(tradeId: String): Boolean = isDemoProject() &&
        (tradeId == project().phase.tradeId || tradeId == source().fixture.project.phase.tradeId)

    /**
     * docs/gewerke-verwalten.md: the suggestions of „Gewerk hinzufügen“: the deleted trades first, then the fixture's
     * standard trades the project lacks, then [ScreenCopy.TradeNew.EXTRA]; none a live trade already has.
     */
    suspend fun tradeSuggestions(): List<String> {
        val live = trades().map { it.name.lowercase(Locale.GERMAN) }.toSet()
        return (deletedTrades().map { it.second } + source().fixture.trades.sortedBy { it.phase }.map { it.name } + ScreenCopy.TradeNew.EXTRA)
            .distinctBy { it.lowercase(Locale.GERMAN) }.filter { it.lowercase(Locale.GERMAN) !in live }
    }

    /** docs/gewerke-verwalten.md: the deleted trades of the active project (id, name), latest phase first, no duplicates. */
    override suspend fun deletedTrades(): List<Pair<String, String>> = storage {
        val rows = db.records().list(SyncTable.Trades.id, activeProjectId()).map { it.deleted to Converters.stringToFields(it.fields) }
        val live = rows.filter { !it.first }.mapNotNull { it.second["id"].asContent() }.toSet()
        rows.filter { it.first }.mapNotNull { (_, f) ->
            val id = f["id"].asContent() ?: return@mapNotNull null
            val name = f["name"].asContent()?.takeIf { it.isNotBlank() } ?: return@mapNotNull null
            if (id in live) null else id to name
        }.distinctBy { it.second.lowercase(Locale.GERMAN) }
    }

    /**
     * docs/gewerke-verwalten.md „Gewerk hinzufügen“ (real projects only): a new `trades` record `t_<random>` (row
     * `<projectId>.<id>`), planned, in the phase after [afterTradeId] (`null`: first); the following trades move one
     * phase on. Its window comes from Beginn/Ende ([start], [end], ISO) or follows the predecessor for one month (GV-A4).
     * A [name] of a deleted trade brings that record back with all its data (same id) instead (GV-A2). A name that a
     * live trade already has is refused with [CaptureRefusal.Duplicate].
     */
    suspend fun addTrade(name: String, afterTradeId: String?, start: String?, end: String?): CaptureResult = refusable {
        if (isDemoProject()) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        val projectId = activeProjectId()
        val title = name.trim()
        val key = title.lowercase(Locale.GERMAN)
        val month = de.baupilot.app.RealProject.month(project().constructionStart)
        val id = transaction {
            requireProject(projectId)
            val live = liveTradeRows(projectId)
            if (live.any { it.second["name"].asContent()?.trim()?.lowercase(Locale.GERMAN) == key }) {
                return@transaction null
            }
            val tombstone = db.records().list(SyncTable.Trades.id, projectId).lastOrNull { row ->
                row.deleted && Converters.stringToFields(row.fields)["name"].asContent()?.trim()?.lowercase(Locale.GERMAN) == key
            }
            val order = live.map { it.first }.toMutableList()
            val index = afterTradeId?.let { after -> live.indexOfFirst { it.second["id"].asContent() == after } + 1 } ?: 0
            val predecessor = order.getOrNull(index - 1)?.let { window(Converters.stringToFields(it.fields)) }
            val changes = linkedMapOf<String, JsonElement>()
            if (start != null) changes["startDate"] = JsonPrimitive(start)
            if (end != null) changes["endDate"] = JsonPrimitive(end)
            val rowId: String
            val tradeId: String
            if (tombstone != null) {
                rowId = tombstone.id
                tradeId = Converters.stringToFields(tombstone.fields)["id"].asContent() ?: return@transaction null
                // Its dates only move when new ones were given; the window then follows them like „Termine bearbeiten“.
                if (start != null || end != null) {
                    val old = window(Converters.stringToFields(tombstone.fields))
                    changes["window"] = windowJson(newWindow(month, start, end, old ?: predecessor))
                }
            } else {
                tradeId = newId("t_")
                rowId = RemoteIds.composite(projectId, tradeId)
                changes += mapOf(
                    "id" to JsonPrimitive(tradeId),
                    "name" to JsonPrimitive(title),
                    "scheduleState" to JsonPrimitive("planned"),
                    "askNow" to JsonPrimitive(false),
                    "window" to windowJson(newWindow(month, start, end, predecessor, follow = true)),
                )
            }
            changes["phase"] = JsonPrimitive(index + 1)
            put(SyncTable.Trades, rowId, projectId, changes, nextSortKey(SyncTable.Trades, projectId))
            enqueueUpsert(SyncTable.Trades, rowId, projectId)
            val placed = db.records().get(SyncTable.Trades.id, rowId) ?: return@transaction null
            order.add(index, placed)
            renumber(projectId, order)
            bumpDataVersion()
            tradeId
        } ?: return@refusable CaptureResult.Refused(CaptureRefusal.Duplicate)
        onOutboxChanged()
        CaptureResult.Ok(id)
    }

    /**
     * GV-A4: Beginn/Ende as months from the Baubeginn; one alone spans a month. Without dates the trade follows [base]
     * ([follow], a new trade) or keeps [base] (a restored one); without either it is the project's first month.
     */
    private fun newWindow(month: Int?, start: String?, end: String?, base: TradeWindow?, follow: Boolean = false): TradeWindow {
        fun at(iso: String?) = iso?.let(PlanShift::parse)?.let { day -> month?.let { max(0.0, PlanShift.month(it, day)) } }
        val a = at(start)
        val b = at(end)
        return when {
            a != null && b != null -> TradeWindow(min(a, b), max(a, b))
            a != null -> TradeWindow(a, a + 1.0)
            b != null -> TradeWindow(max(0.0, b - 1.0), b)
            base == null -> TradeWindow(0.0, 1.0)
            follow -> TradeWindow(base.endMonth, base.endMonth + 1.0)
            else -> base
        }
    }

    /** The live trade rows of [projectId] with their fields, by phase (then sort key). */
    private suspend fun liveTradeRows(projectId: String) =
        db.records().list(SyncTable.Trades.id, projectId).filter { !it.deleted }
            .map { it to Converters.stringToFields(it.fields) }
            .sortedWith(compareBy({ (it.second["phase"] as? JsonPrimitive)?.contentOrNull?.toIntOrNull() ?: Int.MAX_VALUE }, { it.first.sortKey }))

    /** Phases 1…n in [order]; only the rows whose phase changes are written and queued. */
    private suspend fun renumber(projectId: String, order: List<RecordEntity>) {
        order.forEachIndexed { index, row ->
            val f = Converters.stringToFields(row.fields)
            if ((f["phase"] as? JsonPrimitive)?.contentOrNull?.toIntOrNull() == index + 1) return@forEachIndexed
            put(SyncTable.Trades, row.id, projectId, mapOf("phase" to JsonPrimitive(index + 1)))
            enqueueUpsert(SyncTable.Trades, row.id, projectId)
        }
    }

    /** M10 N9 „Firma hinzufügen“: a new `firms` record of the active project (name, e-mail, phone), queued. */
    suspend fun addFirm(
        name: String,
        email: String,
        phone: String,
        contact: String = "",
        tradeId: String? = null,
    ): CaptureResult = refusable {
        val projectId = activeProjectId()
        val id = newId(RemoteIds.FIRM)
        transaction {
            requireProject(projectId)
            val fields = linkedMapOf<String, JsonElement>("id" to JsonPrimitive(id), "name" to JsonPrimitive(name))
            if (email.isNotBlank()) fields["email"] = JsonPrimitive(email)
            if (phone.isNotBlank()) fields["phone"] = JsonPrimitive(phone)
            // M10 (S1-D8): contact person and trade.
            if (contact.isNotBlank()) fields["contact"] = JsonPrimitive(contact)
            if (!tradeId.isNullOrBlank()) fields["tradeId"] = JsonPrimitive(tradeId)
            put(SyncTable.Firms, id, projectId, fields, nextSortKey(SyncTable.Firms, projectId))
            enqueueUpsert(SyncTable.Firms, id, projectId)
            bumpDataVersion()
        }
        onOutboxChanged()
        CaptureResult.Ok(id)
    }

    /** The live trade record of the active project whose `id` field is [tradeId] (row id `<tradeId>` or `<projectId>.<tradeId>`). */
    private suspend fun tradeRow(projectId: String, tradeId: String) =
        db.records().list(SyncTable.Trades.id, projectId).firstOrNull { entity ->
            !entity.deleted && Converters.stringToFields(entity.fields)["id"].asContent() == tradeId
        }

    /** M10 N9 (S1-D7): the stored dates of a trade, or `null` before the first „Sichern“. */
    suspend fun tradeDates(tradeId: String): TradeDates? = storage {
        val row = tradeRow(activeProjectId(), tradeId) ?: return@storage null
        val f = Converters.stringToFields(row.fields)
        if (f["startDate"] == null && f["endDate"] == null && f["acceptanceDate"] == null) return@storage null
        TradeDates(
            f["startDate"].asContent(), f["endDate"].asContent(), f["acceptanceDate"].asContent(),
            (f["showInSchedule"] as? JsonPrimitive)?.booleanOrNull ?: true, (f["remind"] as? JsonPrimitive)?.booleanOrNull ?: true,
        )
    }

    /**
     * M10 N9 „Termine bearbeiten → Sichern“: ISO dates (or null to clear) and the two switches on the trade, queued.
     * Beginn/Ende also move the `window` (GE-D5); a changed end with following open trades asks „Plan anpassen“.
     */
    suspend fun saveTradeDates(tradeId: String, dates: TradeDates): PlanResult = planWrite(tradeId) { f, start, _ ->
        val changes = linkedMapOf<String, JsonElement>(
            "startDate" to (dates.start?.let(::JsonPrimitive) ?: JsonNull),
            "endDate" to (dates.end?.let(::JsonPrimitive) ?: JsonNull),
            "acceptanceDate" to (dates.acceptance?.let(::JsonPrimitive) ?: JsonNull),
            "showInSchedule" to JsonPrimitive(dates.showInSchedule),
            "remind" to JsonPrimitive(dates.remind),
        )
        val window = window(f)
        if (start != null && window != null) {
            val a = dates.start?.let(PlanShift::parse)?.let { max(0.0, PlanShift.month(start, it)) } ?: window.startMonth
            val b = dates.end?.let(PlanShift::parse)?.let { max(0.0, PlanShift.month(start, it)) } ?: window.endMonth
            changes["window"] = windowJson(TradeWindow(min(a, b), b))
        }
        changes
    }

    /**
     * docs/gewerk-erledigt.md „Als erledigt markieren“ (real projects only): done today, the window ends today, a
     * future Beginn becomes today. An end that moved with following open trades asks „Plan anpassen“.
     */
    suspend fun markTradeDone(tradeId: String): PlanResult {
        if (isDemoProject()) return PlanResult(CaptureResult.Refused(CaptureRefusal.UnknownProject))
        return planWrite(tradeId) { f, start, today ->
            val iso = JsonPrimitive(today.toString())
            val changes = linkedMapOf<String, JsonElement>("scheduleState" to JsonPrimitive(PlanShift.DONE), "endDate" to iso)
            val begun = f["startDate"].asContent()?.let(PlanShift::parse)
            if (begun != null && begun > today) changes["startDate"] = iso
            val window = window(f)
            if (start != null && window != null) {
                val b = max(0.0, PlanShift.month(start, today))
                changes["window"] = windowJson(TradeWindow(min(window.startMonth, b), b))
            }
            changes
        }
    }

    /** „Wieder öffnen“: planned again (running when it has begun); the dates stay. */
    suspend fun reopenTrade(tradeId: String): CaptureResult = planWrite(tradeId) { f, start, today ->
        val begun = f["startDate"].asContent()?.let(PlanShift::parse)
            ?: window(f)?.let { w -> start?.let { PlanShift.date(it, w.startMonth) } }
        mapOf("scheduleState" to JsonPrimitive(if (begun != null && begun <= today) "running" else "planned"))
    }.result

    /** „Vorziehen“/„Verschieben“: every following open trade by [days], its window and its set dates. */
    suspend fun shiftFollowingTrades(tradeId: String, days: Int): CaptureResult = refusable {
        val projectId = activeProjectId()
        val start = de.baupilot.app.RealProject.month(project().constructionStart)
        val followers = PlanShift.followers(trades(), tradeId).map { it.id }.toSet()
        if (followers.isEmpty()) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        transaction {
            requireProject(projectId)
            for (row in db.records().list(SyncTable.Trades.id, projectId)) {
                val f = Converters.stringToFields(row.fields)
                if (row.deleted || f["id"].asContent() !in followers) continue
                val changes = linkedMapOf<String, JsonElement>()
                for (key in listOf("startDate", "endDate", "acceptanceDate")) {
                    f[key].asContent()?.let(PlanShift::parse)?.let { changes[key] = JsonPrimitive(it.plusDays(days.toLong()).toString()) }
                }
                val window = window(f)
                if (start != null && window != null) changes["window"] = windowJson(PlanShift.shift(start, window, days.toLong()))
                if (changes.isEmpty()) continue
                put(SyncTable.Trades, row.id, projectId, changes)
                enqueueUpsert(SyncTable.Trades, row.id, projectId)
            }
            bumpDataVersion()
        }
        onOutboxChanged()
        CaptureResult.Ok(tradeId)
    }

    /**
     * Writes [change] (from the trade's fields, the Baubeginn month and today) to the trade and reports how far its
     * effective end moved when following open trades exist.
     */
    private suspend fun planWrite(
        tradeId: String,
        change: (fields: JsonObject, start: Int?, today: LocalDate) -> Map<String, JsonElement>,
    ): PlanResult {
        var days = 0
        var end: String? = null
        val result = refusable {
            val projectId = activeProjectId()
            val start = de.baupilot.app.RealProject.month(project().constructionStart)
            val today = now()
            val saved = transaction {
                requireProject(projectId)
                val row = tradeRow(projectId, tradeId) ?: return@transaction null
                val before = Converters.stringToFields(row.fields)
                val changes = change(before, start, today)
                put(SyncTable.Trades, row.id, projectId, changes)
                enqueueUpsert(SyncTable.Trades, row.id, projectId)
                bumpDataVersion()
                before to JsonObject(before + changes)
            } ?: return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
            onOutboxChanged()
            val old = effectiveEnd(saved.first, start)
            val new = effectiveEnd(saved.second, start)
            if (old != null && new != null && PlanShift.followers(trades(), tradeId).isNotEmpty()) {
                days = PlanShift.days(old, new).toInt()
                end = new.toString()
            }
            CaptureResult.Ok(tradeId)
        }
        return PlanResult(result, if (result is CaptureResult.Ok) days else 0, end)
    }

    private fun window(f: JsonObject): TradeWindow? = try {
        f["window"]?.let { FixtureJson.decodeFromJsonElement(TradeWindow.serializer(), it) }
    } catch (e: SerializationException) {
        null
    } catch (e: IllegalArgumentException) {
        null
    }

    private fun windowJson(window: TradeWindow): JsonElement = FixtureJson.encodeToJsonElement(TradeWindow.serializer(), window)

    /** `endDate`, else the window's end (with a readable Baubeginn). */
    private fun effectiveEnd(f: JsonObject, start: Int?): LocalDate? =
        f["endDate"].asContent()?.let(PlanShift::parse) ?: start?.let { s -> window(f)?.let { PlanShift.date(s, it.endMonth) } }

    /** M10 N5 (S1-D9): the project's own templates, oldest first. */
    suspend fun templates(): List<de.baupilot.data.TemplateRecord> =
        decodeRecords(SyncTable.Templates, de.baupilot.data.TemplateRecord.serializer()).map { it.value }

    // ---- docs/kosten-endpreis.md: final prices, own expenses, budget ----

    override suspend fun costInputs(): de.baupilot.data.CostInputs {
        val tradeRecords = decodeRecords(SyncTable.Trades, Trade.serializer())
        fun JsonElement?.cents() = (this as? JsonPrimitive)?.takeIf { !it.isString }?.longOrNull
        val finals = tradeRecords.mapNotNull { record -> record.fields["finalPriceCents"].cents()?.let { record.value.id to it } }.toMap()
        // docs/eigenleistung.md: Eigenleistung trades with their optional material estimate.
        val selfTrades = tradeRecords
            .filter { (it.fields["selfPerformed"] as? JsonPrimitive)?.takeIf { p -> !p.isString }?.booleanOrNull == true }
            .associate { it.value.id to it.fields["materialEstimateCents"].cents() }
        return de.baupilot.data.CostInputs(
            trades = trades(),
            offers = offers(null),
            awardedOfferIds = offerStates().filterValues { it == STATE_AWARDED }.keys,
            finalPrices = finals,
            expenses = decodeRecords(SyncTable.Expenses, ExpenseRecord.serializer()).map { it.value },
            // FI-D3: once the project has funding rows (deleted ones too), the old budget row no longer counts.
            budget = decodeRecords(SyncTable.Budget, BudgetRecord.serializer()).firstOrNull()?.value
                .takeIf { storage { db.records().list(SyncTable.Funding.id, activeProjectId()) }.isEmpty() },
            selfTrades = selfTrades,
            payments = decodeRecords(SyncTable.Payments, de.baupilot.data.PaymentRecord.serializer()).map { it.value },
            funding = decodeRecords(SyncTable.Funding, FundingRecord.serializer()).map { it.value },
            projectId = activeProjectId(),
            optionalTrades = tradeRecords.filter { it.fields["optional"].flag() }.map { it.value.id }.toSet(),
        )
    }

    /**
     * docs/finanzierung.md „Geldquelle → Sichern“ ([source] id empty: a new one) or „Löschen“ ([delete] the source with
     * [FundingRecord.id]). While the project has no funding rows the legacy budget sources are written first (FI-D3); the
     * budget row stays as it is (it no longer counts once funding rows exist). Every write queues all funding rows again (FI-D6: until the server has the table they fail).
     */
    suspend fun saveFunding(source: FundingRecord?, delete: String? = null, userId: String?): CaptureResult = refusable {
        val projectId = activeProjectId()
        val id = source?.id?.ifEmpty { newId(RemoteIds.FUNDING) }
        val saved = transaction {
            requireProject(projectId)
            if (db.records().list(SyncTable.Funding.id, projectId).isEmpty()) {
                val budgetRow = db.records().list(SyncTable.Budget.id, projectId).firstOrNull { !it.deleted }
                val budget = budgetRow?.let { row ->
                    val fields = Converters.stringToFields(row.fields).filterKeys { it in SyncSchema.tables.getValue(SyncTable.Budget).fixtureFields.keys }
                    runCatching { FixtureJson.decodeFromJsonElement(BudgetRecord.serializer(), JsonObject(fields)) }.getOrNull()
                }
                val legacy = CostModel.legacyFunding(budget, projectId)
                for (old in legacy) {
                    if (old.id == id) continue // a delete below tombstones its row, so the old value never comes back
                    put(SyncTable.Funding, old.id, projectId, fundingFields(old, userId), nextSortKey(SyncTable.Funding, projectId))
                }
            }
            if (delete != null) {
                idRow(SyncTable.Funding, projectId, delete)?.let { row ->
                    db.records().upsert(Converters.toEntity(FieldMerge.touch(Converters.toRecord(row), emptyMap(), stamps.next(), deleted = true)))
                    enqueueUpsert(SyncTable.Funding, row.id, projectId)
                }
            }
            if (source != null && id != null) {
                val row = idRow(SyncTable.Funding, projectId, id)
                val rowId = row?.id ?: id
                put(SyncTable.Funding, rowId, projectId, fundingFields(source.copy(id = id), userId.takeIf { row == null }), nextSortKey(SyncTable.Funding, projectId))
            }
            for (row in db.records().list(SyncTable.Funding.id, projectId).filterNot { it.deleted }) enqueueUpsert(SyncTable.Funding, row.id, projectId)
            bumpDataVersion()
            true
        }
        if (!saved) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        onOutboxChanged()
        CaptureResult.Ok(id ?: delete.orEmpty())
    }

    private fun fundingFields(source: FundingRecord, createdBy: String?): Map<String, JsonElement> {
        val changes = LinkedHashMap<String, JsonElement>(FixtureJson.encodeToJsonElement(FundingRecord.serializer(), source).jsonObject)
        // Loan fields the user cleared (or a kind without them) are written as null so the merge clears them.
        for (key in listOf("interestBp", "drawnCents", "freeUntil")) if (changes[key] == null) changes[key] = JsonNull
        changes["committed"] = JsonPrimitive(source.committed)
        if (createdBy != null) changes["createdBy"] = JsonPrimitive(createdBy)
        return changes
    }

    /** docs/abschlagszahlungen.md „Abschlag → Sichern“ ([payment] id empty: a new one) or its edit, queued like expenses. */
    suspend fun savePayment(payment: de.baupilot.data.PaymentRecord, userId: String?): CaptureResult = refusable {
        val projectId = activeProjectId()
        val id = payment.id.ifEmpty { newId(RemoteIds.PAYMENT) }
        val saved = transaction {
            requireProject(projectId)
            val row = if (payment.id.isEmpty()) null else idRow(SyncTable.Payments, projectId, payment.id) ?: return@transaction false
            val changes = LinkedHashMap<String, JsonElement>(
                FixtureJson.encodeToJsonElement(de.baupilot.data.PaymentRecord.serializer(), payment.copy(id = id)).jsonObject,
            )
            // Percent and fixed amount exclude each other; a cleared field is written as null so the merge clears it.
            for (key in listOf("percentBp", "amountCents", "paidAt", "dueDate")) if (changes[key] == null) changes[key] = JsonNull
            // docs/rechnungen.md: an installment marked open again was paid from nothing.
            if (payment.paidAt == null) changes["splits"] = JsonNull
            if (row == null && userId != null) changes["createdBy"] = JsonPrimitive(userId)
            val rowId = row?.id ?: id
            put(SyncTable.Payments, rowId, projectId, changes, nextSortKey(SyncTable.Payments, projectId))
            enqueueUpsert(SyncTable.Payments, rowId, projectId)
            bumpDataVersion()
            true
        }
        if (!saved) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        onOutboxChanged()
        CaptureResult.Ok(id)
    }

    /**
     * docs/rechnungen.md: screens 71/72 in one transaction. Assigns the invoice [InvoiceSave.documentId] to the target
     * installment (a new fixed one for „Neuer Abschlag“, the „Schlusszahlung“ for a final invoice) and unlinks it from any
     * other; marks it paid or open with its splits; sets the document's status („offen“/„bezahlt“), the read invoice
     * fields (only where none are stored) and, for a paid final invoice, the trade's final price.
     */
    suspend fun saveInvoice(save: de.baupilot.data.InvoiceSave, userId: String?): CaptureResult = refusable {
        val projectId = activeProjectId()
        val today = now().toString()
        var paymentId = ""
        val saved = transaction {
            requireProject(projectId)
            val payments = db.records().list(SyncTable.Payments.id, projectId).filterNot { it.deleted }
                .map { it to Converters.stringToFields(it.fields) }
            val linked = save.documentId?.let { doc -> payments.filter { it.second["documentId"].asContent() == doc } }.orEmpty()
            fun JsonElement?.isNull() = this == null || this is JsonNull
            val target = when (val t = save.target) {
                is de.baupilot.data.InvoiceTarget.Payment -> payments.firstOrNull { it.second["id"].asContent() == t.id } ?: return@transaction false
                // A new or final invoice saved again keeps its own fixed installment.
                de.baupilot.data.InvoiceTarget.Final -> linked.firstOrNull { it.second["title"].asContent() == FINAL_PAYMENT_TITLE }
                de.baupilot.data.InvoiceTarget.New -> linked.firstOrNull { it.second["percentBp"].isNull() && it.second["title"].asContent() == save.title.ifBlank { "Rechnung" } }
            }
            val id = target?.second?.get("id").asContent() ?: newId(RemoteIds.PAYMENT)
            paymentId = id
            val rowId = target?.first?.id ?: id
            for ((row, _) in linked) {
                if (row.id == rowId) continue
                // RE-A13: the installment it leaves was paid through this invoice, so it is open again, without a split.
                put(
                    SyncTable.Payments, row.id, projectId,
                    mapOf("documentId" to JsonNull, "invoiceCents" to JsonNull, "splits" to JsonNull, "paidAt" to JsonNull),
                )
                enqueueUpsert(SyncTable.Payments, row.id, projectId)
            }
            val changes = LinkedHashMap<String, JsonElement>()
            if (target == null) {
                changes["id"] = JsonPrimitive(id)
                changes["tradeId"] = JsonPrimitive(save.tradeId)
                changes["title"] = JsonPrimitive(if (save.target == de.baupilot.data.InvoiceTarget.Final) FINAL_PAYMENT_TITLE else save.title.ifBlank { "Rechnung" }.take(255))
                changes["percentBp"] = JsonNull
                if (userId != null) changes["createdBy"] = JsonPrimitive(userId)
            }
            val fixed = save.target !is de.baupilot.data.InvoiceTarget.Payment
            val amount = if (save.target == de.baupilot.data.InvoiceTarget.Final) save.restCents else save.invoiceCents
            if (fixed && amount != null) changes["amountCents"] = JsonPrimitive(amount)
            if (save.documentId != null) changes["documentId"] = JsonPrimitive(save.documentId)
            if (amount != null) changes["invoiceCents"] = JsonPrimitive(amount)
            when (save.paid) {
                true -> {
                    changes["paidAt"] = JsonPrimitive(save.paidAt ?: today)
                    changes["splits"] = save.splits?.let { FixtureJson.encodeToJsonElement(kotlinx.serialization.builtins.ListSerializer(de.baupilot.data.PaymentSplit.serializer()), it) } ?: JsonNull
                }
                false -> {
                    changes["paidAt"] = JsonNull
                    changes["splits"] = JsonNull
                }
                null -> Unit
            }
            put(SyncTable.Payments, rowId, projectId, changes, nextSortKey(SyncTable.Payments, projectId))
            enqueueUpsert(SyncTable.Payments, rowId, projectId)
            val nowPaid = when (save.paid) {
                null -> target?.second?.get("paidAt").asContent() != null
                else -> save.paid
            }
            val documentId = save.documentId ?: target?.second?.get("documentId").asContent()
            documentId?.let { db.records().get(SyncTable.Documents.id, it) }?.takeIf { !it.deleted && it.projectId == projectId }?.let { doc ->
                val stored = Converters.stringToFields(doc.fields)
                val docChanges = LinkedHashMap<String, JsonElement>()
                docChanges["statusLabel"] = JsonPrimitive(if (nowPaid) INVOICE_PAID else INVOICE_OPEN)
                if (save.documentId != null) {
                    docChanges["invoiceFinal"] = JsonPrimitive(save.target == de.baupilot.data.InvoiceTarget.Final)
                    save.invoiceCents?.let { docChanges["amount"] = JsonPrimitive(Money.format(java.math.BigDecimal.valueOf(it, 2))) }
                    save.read?.invoiceNumber?.takeIf { stored["invoiceNumber"].isNull() }?.let { docChanges["invoiceNumber"] = JsonPrimitive(it.take(64)) }
                    save.read?.invoiceDate?.takeIf { stored["invoiceDate"].isNull() }?.let { docChanges["invoiceDate"] = JsonPrimitive(it) }
                }
                put(SyncTable.Documents, doc.id, projectId, docChanges)
                enqueueUpsert(SyncTable.Documents, doc.id, projectId)
            }
            // A paid final invoice is the trade's final price (docs/kosten-endpreis.md); marked open again it is removed.
            if (save.target == de.baupilot.data.InvoiceTarget.Final && save.paid != null) {
                tradeRow(projectId, save.tradeId)?.let { trade ->
                    val price = save.invoiceCents?.takeIf { save.paid }
                    put(
                        SyncTable.Trades, trade.id, projectId,
                        mapOf("finalPriceCents" to (price?.let(::JsonPrimitive) ?: JsonNull), "finalPriceAt" to (if (price == null) JsonNull else JsonPrimitive(today))),
                    )
                    enqueueUpsert(SyncTable.Trades, trade.id, projectId)
                }
            }
            bumpDataVersion()
            true
        }
        if (!saved) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        onOutboxChanged()
        CaptureResult.Ok(paymentId)
    }

    /** docs/rechnungen.md: ids of the documents stored as final invoices (`invoiceFinal`). */
    override suspend fun finalInvoices(): Set<String> =
        storage { db.records().list(SyncTable.Documents.id, activeProjectId()) }
            .filter { !it.deleted && (Converters.stringToFields(it.fields)["invoiceFinal"] as? JsonPrimitive)?.booleanOrNull == true }
            .map { it.id }
            .toSet()

    /** „Löschen“ on an installment: its record becomes a tombstone and is queued. */
    suspend fun deletePayment(paymentId: String): CaptureResult = refusable {
        val projectId = activeProjectId()
        val deleted = transaction {
            requireProject(projectId)
            val row = idRow(SyncTable.Payments, projectId, paymentId) ?: return@transaction false
            db.records().upsert(Converters.toEntity(FieldMerge.touch(Converters.toRecord(row), emptyMap(), stamps.next(), deleted = true)))
            enqueueUpsert(SyncTable.Payments, row.id, projectId)
            bumpDataVersion()
            true
        }
        if (!deleted) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        onOutboxChanged()
        CaptureResult.Ok(paymentId)
    }

    /**
     * docs/eigenleistung.md „Eigenleistung“: marks the trade as done by the owners ([self]) with an optional material
     * estimate, or back to a normal trade (the estimate is cleared). Offers stay untouched (EL-D2). Queued like `trades`.
     */
    suspend fun setSelfPerformed(tradeId: String, self: Boolean, estimateCents: Long?): CaptureResult = refusable {
        val projectId = activeProjectId()
        val saved = transaction {
            requireProject(projectId)
            val row = tradeRow(projectId, tradeId) ?: return@transaction false
            put(
                SyncTable.Trades, row.id, projectId,
                mapOf(
                    "selfPerformed" to JsonPrimitive(self),
                    "materialEstimateCents" to (estimateCents?.takeIf { self }?.let(::JsonPrimitive) ?: JsonNull),
                ),
            )
            enqueueUpsert(SyncTable.Trades, row.id, projectId)
            bumpDataVersion()
            true
        }
        if (!saved) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        onOutboxChanged()
        CaptureResult.Ok(tradeId)
    }

    /**
     * docs/haus-fragen.md „Als optional markieren“ / „Fest einplanen“ (real projects only): `trades.optional`, queued.
     */
    suspend fun setTradeOptional(tradeId: String, optional: Boolean): CaptureResult = refusable {
        if (isDemoProject()) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        val projectId = activeProjectId()
        val saved = transaction {
            requireProject(projectId)
            val row = tradeRow(projectId, tradeId) ?: return@transaction false
            put(SyncTable.Trades, row.id, projectId, mapOf("optional" to JsonPrimitive(optional)))
            enqueueUpsert(SyncTable.Trades, row.id, projectId)
            bumpDataVersion()
            true
        }
        if (!saved) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        onOutboxChanged()
        CaptureResult.Ok(tradeId)
    }

    /** OB-35b: the local flag „house questions done or dismissed“ of a project (device only, no schema field). */
    private fun houseKey(projectId: String) = HOUSE_DONE_PREFIX + projectId

    /**
     * OB-35b, ES-4: the Zeitplan card: not applied (`projects.basement` empty, synced), not dismissed on this device
     * (the local flag now means only „Nicht mehr anzeigen“) and „Erste Schritte“ not showing.
     */
    override suspend fun houseQuestionsOpen(): Boolean =
        !isDemoProject() && basement().isEmpty() && storage { db.state().get(houseKey(activeProjectId())) } == null &&
            firstSteps() == null

    /** docs/ux-review-2-erster-start.md ES-3: „open“ after „Bauvorhaben anlegen“ on this device, then „hidden“ or „done“. */
    private fun firstStepsKey(projectId: String) = FIRST_STEPS_PREFIX + projectId

    /** ES-3: set by a successful „Bauvorhaben anlegen“ (device only, no schema field). */
    suspend fun openFirstSteps(projectId: String) = storage {
        db.state().put(SyncStateEntity(firstStepsKey(projectId), FIRST_STEPS_OPEN))
        bumpDataVersion()
    }

    /** ES-3 „Ausblenden“: gone for good on this device. */
    suspend fun hideFirstSteps() {
        val projectId = activeProjectId()
        transaction {
            db.state().put(SyncStateEntity(firstStepsKey(projectId), FIRST_STEPS_HIDDEN))
            bumpDataVersion()
        }
    }

    /** ES-2 step 3: an invitation was sent from this device (open invitations are not visible offline). */
    suspend fun markInvited() {
        val projectId = activeProjectId()
        transaction {
            db.state().put(SyncStateEntity(FIRST_STEPS_INVITED_PREFIX + projectId, "1"))
            bumpDataVersion()
        }
    }

    /**
     * ES-2/ES-3: the four steps of a project created on this device, or `null` (demo, never opened, hidden, done). All
     * four done turns the state into „done“, so the card stays away even when e.g. the only document is deleted later.
     */
    override suspend fun firstSteps(): de.baupilot.app.FirstSteps? {
        if (isDemoProject()) return null
        val projectId = activeProjectId()
        if (storage { db.state().get(firstStepsKey(projectId)) } != FIRST_STEPS_OPEN) return null
        val basement = basement().isNotEmpty()
        val (firmTarget, firms, members, documents, invited) = storage {
            suspend fun live(table: SyncTable) = db.records().list(table.id, projectId).filter { !it.deleted }
            val firmRows = live(SyncTable.Firms).map { Converters.stringToFields(it.fields) }
            val withFirm = firmRows.mapNotNull { it["tradeId"].asContent() }.toSet()
            // Step 2: the first trade in phase order that is not done, not self-performed and has no firm.
            val target = liveTradeRows(projectId).map { it.second }.firstOrNull { f ->
                val id = f["id"].asContent()
                id != null && id !in withFirm && f["scheduleState"].asContent() != PlanShift.DONE &&
                    (f["selfPerformed"] as? JsonPrimitive)?.takeIf { !it.isString }?.booleanOrNull != true
            }?.get("id").asContent()
            FirstStepsRead(
                target, firmRows.isNotEmpty(), live(SyncTable.Members).size, live(SyncTable.Documents).isNotEmpty(),
                db.state().get(FIRST_STEPS_INVITED_PREFIX + projectId) != null,
            )
        }
        val done = listOf(basement, firms, members > 1 || invited, documents)
        if (done.all { it }) {
            storage { db.state().put(SyncStateEntity(firstStepsKey(projectId), FIRST_STEPS_DONE)) }
            return null
        }
        return de.baupilot.app.FirstSteps(done, firmTarget)
    }

    private data class FirstStepsRead(val firmTarget: String?, val firms: Boolean, val members: Int, val documents: Boolean, val invited: Boolean)

    /** OB-35a „Nicht mehr anzeigen“: the Zeitplan card stays away for this project on this device. */
    suspend fun dismissHouseQuestions() {
        if (isDemoProject()) return
        val projectId = activeProjectId()
        transaction {
            db.state().put(SyncStateEntity(houseKey(projectId), "1"))
            bumpDataVersion()
        }
    }

    override suspend fun planTemplate(): List<de.baupilot.app.PlanTrade> =
        source().fixture.trades.sortedBy { it.phase }.map { de.baupilot.app.PlanTrade(it.id, it.name, it.window) }

    override suspend fun liveTrades(): List<de.baupilot.app.LiveTrade>? {
        if (isDemoProject()) return null
        val projectId = activeProjectId()
        return storage { liveTradesOf(projectId, liveTradeRows(projectId)) }
    }

    /** OB-35d: the live trades with the first reason that keeps each one (done, firm, offers, payments, inspections, documents). */
    private suspend fun liveTradesOf(projectId: String, rows: List<Pair<RecordEntity, JsonObject>>): List<de.baupilot.app.LiveTrade> {
        suspend fun fieldsOf(table: SyncTable) =
            db.records().list(table.id, projectId).filter { !it.deleted }.map { Converters.stringToFields(it.fields) }
        suspend fun trades(table: SyncTable, keep: (JsonObject) -> Boolean = { true }) =
            fieldsOf(table).filter(keep).mapNotNull { it["tradeId"].asContent() }.toSet()
        val offers = fieldsOf(SyncTable.Offers)
        val awarded = offers.filter { it["state"].asContent() == STATE_AWARDED }.mapNotNull { it["tradeId"].asContent() }.toSet()
        val firms = trades(SyncTable.Firms) + awarded
        val offered = offers.mapNotNull { it["tradeId"].asContent() }.toSet()
        val paid = trades(SyncTable.Payments) + trades(SyncTable.Expenses)
        val inspected = trades(SyncTable.Steps) + trades(SyncTable.Defects) + trades(SyncTable.Inspections) { it["signedAt"].asContent() != null }
        val documents = trades(SyncTable.Documents)
        return rows.mapNotNull { (_, f) ->
            val id = f["id"].asContent() ?: return@mapNotNull null
            val reason = when {
                f["scheduleState"].asContent() == PlanShift.DONE -> de.baupilot.app.HouseQuestions.KEPT_DONE
                id in firms -> de.baupilot.app.HouseQuestions.KEPT_FIRM
                id in offered -> de.baupilot.app.HouseQuestions.KEPT_OFFERS
                id in paid || f["finalPriceCents"].let { it is JsonPrimitive && it.contentOrNull != null } -> de.baupilot.app.HouseQuestions.KEPT_PAYMENTS
                id in inspected -> de.baupilot.app.HouseQuestions.KEPT_INSPECTIONS
                id in documents -> de.baupilot.app.HouseQuestions.KEPT_DOCUMENTS
                else -> null
            }
            de.baupilot.app.LiveTrade(id, f["name"].asContent().orEmpty(), window(f) ?: TradeWindow(0.0, 0.0), f["optional"].flag(), reason)
        }
    }

    /**
     * docs/haus-fragen.md „Zeitplan übernehmen“ (real projects only), also again later (OB-35d): the plan of [answers]
     * over the standard list and the live trades in one transaction. Removed trades become tombstones (Gewerk
     * hinzufügen brings them back); a planned trade with a tombstone (same id or name) comes back with its data, else
     * it is a new `t_<random>` record; protected and own trades only get their phase. Phases run 1…n; only changed rows
     * are written. Question 6 (OB-36) marks the trades before the running one done (dates stay, no „Plan anpassen“)
     * and the running one „running“; a done trade is never reset. A known basement answer sets `projects.basement`.
     * The project's questions count as answered (OB-35b). [CaptureResult.Ok] carries the first open trade (OB-41a,
     * empty when there is none).
     */
    suspend fun applyHousePlan(answers: de.baupilot.app.HouseAnswers): CaptureResult = refusable {
        if (isDemoProject()) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        val projectId = activeProjectId()
        val template = planTemplate()
        val stored = project()
        val start = de.baupilot.app.RealProject.month(stored.constructionStart)
        // FE-1/FE-2: questions 6 and 7 write `constructionStart` / `moveIn` only when changed („März 2027“, cleared `""`).
        val projectChanges = linkedMapOf<String, JsonElement>()
        answers.start?.takeIf { it != de.baupilot.app.HouseQuestions.monthLabel(stored.constructionStart) }
            ?.let { projectChanges["constructionStart"] = JsonPrimitive(it) }
        answers.moveIn?.takeIf { it != de.baupilot.app.HouseQuestions.monthLabel(stored.moveIn) }
            ?.let { projectChanges["moveIn"] = JsonPrimitive(it) }
        val first = transaction {
            requireProject(projectId)
            val live = liveTradeRows(projectId)
            val rows = live.mapNotNull { pair -> pair.second["id"].asContent()?.let { it to pair } }.toMap()
            val prefab = construction() == de.baupilot.app.HouseQuestions.PREFAB_CONSTRUCTION
            val plan = de.baupilot.app.HouseQuestions.plan(template, answers, liveTradesOf(projectId, live), start, stored.moveIn, prefab)
            for (gone in plan.removed) {
                val row = gone.liveId?.let(rows::get)?.first ?: continue
                db.records().upsert(Converters.toEntity(FieldMerge.touch(Converters.toRecord(row), emptyMap(), stamps.next(), deleted = true)))
                enqueueUpsert(SyncTable.Trades, row.id, projectId)
            }
            val before = plan.before.map { it.key }.toSet()
            // Per planned trade: its id, whether it is optional and whether it is done after the write.
            val written = mutableListOf<Triple<String, Boolean, Boolean>>()
            var running: String? = null
            // UX4-A: the trades the Hausanbieter takes (OB-35d: only unprotected ones carry a provider hint).
            val provided = mutableListOf<String>()
            plan.trades.forEachIndexed { index, trade ->
                val changes = linkedMapOf<String, JsonElement>()
                val rowId: String
                val tradeId: String
                val state: String?
                val existing = trade.id?.let(rows::get)
                if (existing != null) {
                    val (row, f) = existing
                    rowId = row.id
                    tradeId = trade.id
                    state = f["scheduleState"].asContent()
                    if ((f["phase"] as? JsonPrimitive)?.contentOrNull?.toIntOrNull() != index + 1) changes["phase"] = JsonPrimitive(index + 1)
                    if (!trade.locked) {
                        if (window(f) != trade.window) changes["window"] = windowJson(trade.window)
                        if (f["optional"].flag() != trade.optional) changes["optional"] = JsonPrimitive(trade.optional)
                    }
                } else {
                    val key = trade.name.trim().lowercase(Locale.GERMAN)
                    val tombstone = db.records().list(SyncTable.Trades.id, projectId).lastOrNull { row ->
                        val f = Converters.stringToFields(row.fields)
                        row.deleted && (f["id"].asContent() == trade.key || f["name"].asContent()?.trim()?.lowercase(Locale.GERMAN) == key)
                    }
                    val back = tombstone?.let { Converters.stringToFields(it.fields) }
                    val backId = back?.get("id").asContent()
                    if (tombstone != null && backId != null && backId !in rows) {
                        rowId = tombstone.id
                        tradeId = backId
                        state = back?.get("scheduleState").asContent()
                    } else {
                        tradeId = newId("t_")
                        rowId = RemoteIds.composite(projectId, tradeId)
                        state = "planned"
                        changes += mapOf(
                            "id" to JsonPrimitive(tradeId),
                            "name" to JsonPrimitive(trade.name),
                            "scheduleState" to JsonPrimitive("planned"),
                            "askNow" to JsonPrimitive(false),
                        )
                    }
                    changes["phase"] = JsonPrimitive(index + 1)
                    changes["window"] = windowJson(trade.window)
                    changes["optional"] = JsonPrimitive(trade.optional)
                }
                var done = state == PlanShift.DONE
                if (!done && trade.key in before) {
                    changes["scheduleState"] = JsonPrimitive(PlanShift.DONE)
                    done = true
                } else if (!done && trade.key == plan.progress) {
                    if (state != "running") changes["scheduleState"] = JsonPrimitive("running")
                }
                if (trade.key == plan.progress) running = tradeId
                if (trade.provider != null) {
                    provided += tradeId
                    changes["statusLabel"] = JsonPrimitive(DocumentDetails.AWARDED)
                }
                written += Triple(tradeId, trade.optional, done)
                if (changes.isEmpty()) return@forEachIndexed
                put(SyncTable.Trades, rowId, projectId, changes, nextSortKey(SyncTable.Trades, projectId))
                enqueueUpsert(SyncTable.Trades, rowId, projectId)
            }
            if (provided.isNotEmpty()) awardProvider(projectId, provided)
            if (plan.basement.isNotEmpty()) projectChanges["basement"] = JsonPrimitive(plan.basement)
            if (projectChanges.isNotEmpty()) {
                put(SyncTable.Projects, projectId, projectId, projectChanges)
                enqueueUpsert(SyncTable.Projects, projectId, projectId)
            }
            db.state().put(SyncStateEntity(houseKey(projectId), "1"))
            bumpDataVersion()
            running ?: written.firstOrNull { !it.second && !it.third }?.first
        }
        onOutboxChanged()
        CaptureResult.Ok(first.orEmpty())
    }

    /**
     * docs/ux-review-4.md UX4-A (inside the plan's transaction): the firm „Hausanbieter“ (the existing one on a later
     * apply, so there is never a second) and per trade of [tradeIds] an awarded offer of it without a price, meta
     * „über Hausanbieter“. No award mail and no notification: the firm has no address and there is no offer.
     */
    private suspend fun awardProvider(projectId: String, tradeIds: List<String>) {
        val now = clock.instant().toString()
        val existing = providerOf(projectId)
        val firmId = existing?.firmId ?: newId(RemoteIds.FIRM).also { id ->
            put(
                SyncTable.Firms, id, projectId,
                mapOf("id" to JsonPrimitive(id), "name" to JsonPrimitive(de.baupilot.app.Provider.NAME), "tradeId" to JsonPrimitive(tradeIds.first())),
                nextSortKey(SyncTable.Firms, projectId),
            )
            enqueueUpsert(SyncTable.Firms, id, projectId)
        }
        val name = existing?.name ?: de.baupilot.app.Provider.NAME
        for (tradeId in tradeIds) {
            val id = newId("of_")
            put(
                SyncTable.Offers, id, projectId,
                mapOf(
                    "id" to JsonPrimitive(id), "tradeId" to JsonPrimitive(tradeId), "firm" to JsonPrimitive(name),
                    "firmId" to JsonPrimitive(firmId), "price" to JsonPrimitive(""), "best" to JsonPrimitive(false),
                    "pending" to JsonPrimitive(false), "meta" to JsonPrimitive(de.baupilot.app.HouseQuestions.PROVIDER),
                    "state" to JsonPrimitive(STATE_AWARDED), "awardedAt" to JsonPrimitive(now),
                ),
                nextSortKey(SyncTable.Offers, projectId),
            )
            enqueueUpsert(SyncTable.Offers, id, projectId)
        }
    }

    /** UX4-A: the firm of the offers „über Hausanbieter“ of [projectId] with the trades it takes; `null` without one. */
    private suspend fun providerOf(projectId: String): de.baupilot.app.Provider? {
        val offers = db.records().list(SyncTable.Offers.id, projectId).filter { !it.deleted }.map { Converters.stringToFields(it.fields) }
            .filter { it["meta"].asContent() == de.baupilot.app.HouseQuestions.PROVIDER && it["state"].asContent() == STATE_AWARDED }
        val firmId = offers.firstNotNullOfOrNull { it["firmId"].asContent() } ?: return null
        val row = db.records().list(SyncTable.Firms.id, projectId)
            .firstOrNull { !it.deleted && Converters.stringToFields(it.fields)["id"].asContent() == firmId } ?: return null
        val firm = Converters.stringToFields(row.fields)
        return de.baupilot.app.Provider(
            firmId = firmId,
            rowId = row.id,
            name = firm["name"].asContent().orEmpty(),
            contact = firm["contact"].asContent().orEmpty(),
            email = firm["email"].asContent().orEmpty(),
            phone = firm["phone"].asContent().orEmpty(),
            trades = offers.filter { it["firmId"].asContent() == firmId }.mapNotNull { it["tradeId"].asContent() }.toSet(),
        )
    }

    override suspend fun provider(): de.baupilot.app.Provider? =
        if (isDemoProject()) null else activeProjectId().let { id -> storage { providerOf(id) } }

    /**
     * UX4-A „Hausanbieter bearbeiten → Sichern“: the firm's name, contact, e-mail and phone, and the `firm` name of
     * every offer with its id, queued. Refused without a Hausanbieter.
     */
    suspend fun saveProvider(name: String, contact: String, email: String, phone: String): CaptureResult = refusable {
        val projectId = activeProjectId()
        val saved = transaction {
            requireProject(projectId)
            val provider = providerOf(projectId) ?: return@transaction false
            fun text(value: String): JsonElement = value.ifBlank { null }?.let(::JsonPrimitive) ?: JsonNull
            put(
                SyncTable.Firms, provider.rowId, projectId,
                mapOf("name" to JsonPrimitive(name), "contact" to text(contact), "email" to text(email), "phone" to text(phone)),
            )
            enqueueUpsert(SyncTable.Firms, provider.rowId, projectId)
            for (row in db.records().list(SyncTable.Offers.id, projectId)) {
                if (row.deleted || Converters.stringToFields(row.fields)["firmId"].asContent() != provider.firmId) continue
                put(SyncTable.Offers, row.id, projectId, mapOf("firm" to JsonPrimitive(name)))
                enqueueUpsert(SyncTable.Offers, row.id, projectId)
            }
            bumpDataVersion()
            true
        }
        if (!saved) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        onOutboxChanged()
        CaptureResult.Ok(name)
    }

    /** „Endpreis eintragen“: the trade's final price in cents (`null` clears it) and today as `finalPriceAt`, queued. */
    suspend fun setFinalPrice(tradeId: String, cents: Long?): CaptureResult = refusable {
        val projectId = activeProjectId()
        val today = now().toString()
        val saved = transaction {
            requireProject(projectId)
            val row = tradeRow(projectId, tradeId) ?: return@transaction false
            put(
                SyncTable.Trades, row.id, projectId,
                mapOf(
                    "finalPriceCents" to (cents?.let(::JsonPrimitive) ?: JsonNull),
                    "finalPriceAt" to (if (cents == null) JsonNull else JsonPrimitive(today)),
                ),
            )
            enqueueUpsert(SyncTable.Trades, row.id, projectId)
            bumpDataVersion()
            true
        }
        if (!saved) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        onOutboxChanged()
        CaptureResult.Ok(tradeId)
    }

    /** „Ausgabe hinzufügen“ ([expense] id empty: a new one) or its edit; [userId] becomes `createdBy` of a new one. */
    suspend fun saveExpense(expense: ExpenseRecord, userId: String?, receipt: ImportSource? = null): CaptureResult = refusable { created ->
        val projectId = activeProjectId()
        val id = expense.id.ifEmpty { newId(RemoteIds.EXPENSE) }
        // docs/ux-review-2-scannen.md SC-5: the drafted receipt is filed only now, with the expense in one transaction.
        val stored = receipt?.let { source ->
            val (pdf, refusal) = storeDocumentFile(projectId, source, created)
            pdf ?: return@refusable CaptureResult.Refused(refusal ?: CaptureRefusal.StorageFailed)
        }
        val record = if (stored != null) expense.copy(id = id, documentId = stored.id) else expense.copy(id = id)
        val saved = transaction {
            requireProject(projectId)
            val row = if (expense.id.isEmpty()) null else expenseRow(projectId, expense.id) ?: return@transaction false
            if (stored != null) {
                val title = ("Beleg · " + expense.title.trim()).take(TITLE_MAX)
                putDocument(projectId, stored, "invoice", expense.tradeId, title)
            }
            val fields = FixtureJson.encodeToJsonElement(ExpenseRecord.serializer(), record).jsonObject
            val changes = LinkedHashMap<String, JsonElement>(fields)
            // An optional field the user cleared is written as null, so the merge clears it everywhere.
            if (expense.vendor == null) changes["vendor"] = JsonNull
            if (expense.tradeId == null) changes["tradeId"] = JsonNull
            if (row == null && userId != null) changes["createdBy"] = JsonPrimitive(userId)
            val rowId = row?.id ?: id
            put(SyncTable.Expenses, rowId, projectId, changes, nextSortKey(SyncTable.Expenses, projectId))
            enqueueUpsert(SyncTable.Expenses, rowId, projectId)
            bumpDataVersion()
            true
        }
        if (!saved) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        onOutboxChanged()
        CaptureResult.Ok(id)
    }

    /** „Löschen“ on an expense: its record becomes a tombstone and is queued. */
    suspend fun deleteExpense(expenseId: String): CaptureResult = refusable {
        val projectId = activeProjectId()
        val deleted = transaction {
            requireProject(projectId)
            val row = expenseRow(projectId, expenseId) ?: return@transaction false
            db.records().upsert(Converters.toEntity(FieldMerge.touch(Converters.toRecord(row), emptyMap(), stamps.next(), deleted = true)))
            enqueueUpsert(SyncTable.Expenses, row.id, projectId)
            bumpDataVersion()
            true
        }
        if (!deleted) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        onOutboxChanged()
        CaptureResult.Ok(expenseId)
    }

    /** „Budget → Sichern“: the project's one budget row (`<projectId>.budget` when there is none yet), queued. */
    suspend fun saveBudget(budget: BudgetRecord): CaptureResult = refusable {
        val projectId = activeProjectId()
        transaction {
            requireProject(projectId)
            val rowId = db.records().list(SyncTable.Budget.id, projectId).firstOrNull { !it.deleted }?.id ?: "$projectId.budget"
            put(SyncTable.Budget, rowId, projectId, FixtureJson.encodeToJsonElement(BudgetRecord.serializer(), budget).jsonObject)
            enqueueUpsert(SyncTable.Budget, rowId, projectId)
            bumpDataVersion()
        }
        onOutboxChanged()
        CaptureResult.Ok(projectId)
    }

    private suspend fun expenseRow(projectId: String, expenseId: String) = idRow(SyncTable.Expenses, projectId, expenseId)

    private suspend fun idRow(table: SyncTable, projectId: String, id: String) =
        db.records().list(table.id, projectId).firstOrNull { entity ->
            !entity.deleted && Converters.stringToFields(entity.fields)["id"].asContent() == id
        }

    /** M10 „Daten exportieren“: id and the live rows of every table of the active project. */
    suspend fun exportTables(): Pair<String, Map<String, List<JsonObject>>> {
        val projectId = activeProjectId()
        return projectId to storage {
            SyncTable.entries.associate { table ->
                table.id to db.records().list(table.id, projectId).filterNot { it.deleted }
                    .map { Converters.stringToFields(it.fields) }
            }
        }
    }

    /** M10 N5 „Vorlage anlegen“: a new template of the active project, queued. */
    suspend fun addTemplate(title: String, text: String): CaptureResult = refusable {
        val projectId = activeProjectId()
        val id = newId("tpl_")
        transaction {
            requireProject(projectId)
            val fields = mapOf("id" to JsonPrimitive(id), "title" to JsonPrimitive(title), "text" to JsonPrimitive(text))
            put(SyncTable.Templates, id, projectId, fields, nextSortKey(SyncTable.Templates, projectId))
            enqueueUpsert(SyncTable.Templates, id, projectId)
            bumpDataVersion()
        }
        onOutboxChanged()
        CaptureResult.Ok(id)
    }

    /** W2: stores one settings switch on the device (not synced; the notification keys also go to the user prefs). */
    suspend fun setPreference(key: String, on: Boolean) {
        require(key in Preferences.KEYS) { "Unknown preference $key" }
        storage { db.state().put(SyncStateEntity(PREF_PREFIX + key, on.toString())) }
    }

    override suspend fun notifications(): List<NotificationGroup> {
        val groups = LinkedHashMap<String, MutableList<NotificationItem>>()
        val accepted = decodeRecords(SyncTable.Notifications, NotificationItem.serializer()) { record ->
            when {
                record.fields["group"].asContent() == null -> "missing group"
                !decodes { NotificationKind.of(record.value.kind, "notifications.items.kind") } -> "unknown notification kind"
                !decodes { RouteParser.target(record.value.target, "notifications.items.target") } -> "malformed notification target"
                else -> null
            }
        }
        for (record in accepted) {
            val read = record.fields["readAt"].asContent() != null
            groups.getOrPut(record.fields["group"].asContent()!!) { ArrayList() } +=
                if (read) record.value.copy(unread = false) else record.value
        }
        return groups.map { (title, items) -> NotificationGroup(title, items) }
    }

    /** The fixture's inspections with the N1 content laid over them (cached per fixture and N1 text). */
    private fun designInspections(): JsonObject {
        val source = source()
        val n1 = n1Json()
        cachedInspections?.takeIf { it.first === source && it.second == n1 }?.let { return it.third }
        val inspections = source.fixture.inspections
        val merged = (if (n1 == null) inspections else de.baupilot.data.N1Content.overlay(inspections, n1)).jsonObject
        cachedInspections = Triple(source, n1, merged)
        return merged
    }

    override suspend fun inspections(): JsonElement {
        val base = designInspections()
        val overview = base["overview"]?.jsonObject ?: throw RepositoryException.Decoding("inspections.overview")
        val statusLabels = overview["statusLabels"] as? JsonObject
        val fixtureRows = (overview["rows"] as? JsonArray).orEmpty().map { it.jsonObject }
        val live = decodeRecords(SyncTable.Inspections, OverviewRow.serializer()) { record ->
            val row = record.value
            when {
                row.sub.value == null -> "overview row without android sub"
                !decodes { InspectionStatus.of(row.status, "overview.status") } -> "overview row with an unknown status"
                statusLabels?.get(row.status) == null -> "overview row whose status has no label"
                !decodes { RouteParser.route(row.route, "overview.route") } -> "overview row with a malformed route"
                else -> null
            }
        }.map { it.fixtureFields }
        // The protocol screens need an accepted or reserved row of their trade: another status, a missing or a skipped
        // row is replaced by the fixture's row of that trade (I17).
        val rows = ArrayList(live)
        for (tradeId in ScreenCopy.Protocol.TRADES.takeIf { isDemoProject() }.orEmpty()) {
            val usable = rows.any { it["tradeId"].asContent() == tradeId && hasBanner(it["status"].asContent()) }
            if (usable) continue
            val fixtureRow = fixtureRows.firstOrNull { it["tradeId"].asContent() == tradeId } ?: continue
            val at = rows.indexOfFirst { it["tradeId"].asContent() == tradeId }
            rows.removeAll { it["tradeId"].asContent() == tradeId }
            rows.add(if (at >= 0) minOf(at, rows.size) else minOf(fixtureRows.indexOf(fixtureRow), rows.size), fixtureRow)
        }
        return JsonObject(base + ("overview" to JsonObject(overview + ("rows" to JsonArray(rows)))))
    }

    private fun hasBanner(status: String?): Boolean =
        status != null && decodes { InspectionStatus.of(status, "overview.status") } &&
            ScreenCopy.Protocol.bannerTone(InspectionStatus.of(status, "overview.status")) != null

    /** True when [check] passes a decoder that signals a malformed value with [RepositoryException.Decoding]. */
    private inline fun decodes(check: () -> Any?): Boolean = try {
        check()
        true
    } catch (e: RepositoryException.Decoding) {
        false
    }

    override suspend fun measurements(): JsonElement = source().fixture.measurements

    override suspend fun screen(name: String): JsonElement? =
        (source().fixture.screens as? JsonObject)?.get(name)

    // ---- write side (CaptureRepository): one Room transaction per write (I3) ----

    override suspend fun recordStep(capture: StepCapture): CaptureResult = refusable {
        val projectId = activeProjectId()
        val id = StepKeys.recordId(projectId, capture.stepKey)
        transaction {
            requireProject(projectId)
            val changes = linkedMapOf<String, JsonElement>(
                "stepKey" to JsonPrimitive(capture.stepKey),
                "tradeId" to JsonPrimitive(capture.tradeId),
                "capturedAt" to JsonPrimitive(clock.instant().toString()),
            )
            capture.status?.let { changes["status"] = JsonPrimitive(it.name.lowercase(Locale.ROOT)) }
            if (capture.values.isNotEmpty()) {
                // M9: values are merged key by key, so one input (W12 end reading) keeps the others (start time).
                val stored = db.records().get(SyncTable.Steps.id, id)?.let { Converters.stringToFields(it.fields)["values"] as? JsonObject }
                changes["values"] = JsonObject(stored.orEmpty() + capture.values)
            }
            put(SyncTable.Steps, id, projectId, changes)
            enqueueUpsert(SyncTable.Steps, id, projectId)
            bumpDataVersion()
        }
        onOutboxChanged()
        CaptureResult.Ok(id)
    }

    override suspend fun addPhoto(owner: PhotoOwner, photoId: String, file: File): CaptureResult = refusable { created ->
        created += file
        if (!file.isFile || file.length() == 0L) return@refusable CaptureResult.Refused(CaptureRefusal.StorageFailed)
        val projectId = activeProjectId()
        ExifScrubber.stripLocation(file)
        val sha = files.sha256(file)
        val path = try {
            files.relative(file)
        } catch (e: IllegalArgumentException) {
            return@refusable CaptureResult.Refused(CaptureRefusal.StorageFailed)
        }
        // The shot must lie in this project's directory, or the orphan sweep would delete it as unreferenced.
        if (!path.startsWith("projects/$projectId/")) return@refusable CaptureResult.Refused(CaptureRefusal.StorageFailed)
        val takenAt = clock.instant().toString()
        val enqueues = transaction {
            requireProject(projectId)
            val (ownerTable, ownerId) = when (owner) {
                is PhotoOwner.Step -> {
                    val stepId = StepKeys.recordId(projectId, owner.stepKey)
                    if (db.records().get(SyncTable.Steps.id, stepId) == null) {
                        put(
                            SyncTable.Steps, stepId, projectId,
                            mapOf(
                                "stepKey" to JsonPrimitive(owner.stepKey),
                                "tradeId" to JsonPrimitive(owner.tradeId),
                                "capturedAt" to JsonPrimitive(takenAt),
                            ),
                        )
                    }
                    SyncTable.Steps.id to stepId
                }
                is PhotoOwner.DefectDraft -> {
                    // A shot that arrives after Abbrechen belongs to nobody: refuse it, the file is deleted (M5).
                    if (db.state().get(DISCARDED_PREFIX + owner.draftId) != null) return@transaction null
                    SyncTable.Defects.id to owner.draftId
                }
            }
            put(
                SyncTable.Photos, photoId, projectId,
                mapOf(
                    "ownerTable" to JsonPrimitive(ownerTable),
                    "ownerId" to JsonPrimitive(ownerId),
                    "fileId" to JsonPrimitive(photoId),
                    "sha256" to JsonPrimitive(sha),
                    "takenAt" to JsonPrimitive(takenAt),
                    "bytes" to JsonPrimitive(file.length()),
                ),
                sortKey = nextSortKey(SyncTable.Photos, projectId),
            )
            // A draft that Sichern already saved owns this photo as a defect: queue it like the others (M5).
            val savedDefect = if (owner is PhotoOwner.DefectDraft) {
                db.records().get(SyncTable.Defects.id, ownerId)?.takeIf { !it.deleted }
            } else {
                null
            }
            val sync = owner is PhotoOwner.Step || savedDefect != null
            if (sync) {
                enqueueUpload(SyncBucket.Photos, photoId, projectId, path, remoteName(projectId, "photos", photoId, "jpg"), "image/jpeg", sha)
                enqueueUpsert(SyncTable.Photos, photoId, projectId)
            }
            if (owner is PhotoOwner.Step) enqueueUpsert(SyncTable.Steps, ownerId, projectId)
            if (savedDefect != null) {
                val label = Converters.stringToFields(savedDefect.fields)["deadlineLabel"].asContent().orEmpty()
                val count = draftPhotos(projectId, ownerId).size
                put(
                    SyncTable.Defects, ownerId, projectId,
                    mapOf("photos" to JsonPrimitive(count), "meta" to JsonPrimitive(defectMeta(label, count))),
                )
                enqueueUpsert(SyncTable.Defects, ownerId, projectId)
            }
            bumpDataVersion()
            sync
        }
        if (enqueues == null) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        if (enqueues) onOutboxChanged()
        CaptureResult.Ok(photoId)
    }

    override suspend fun discardDraft(draftId: String) {
        val projectId = try {
            activeProjectId()
        } catch (e: RepositoryException.NoProject) {
            return
        }
        val removed = transaction {
            // A draft that was saved owns its photos as a defect; they are no longer discardable.
            if (db.records().get(SyncTable.Defects.id, draftId) != null) return@transaction emptyList()
            val rows = draftPhotos(projectId, draftId).map { it.first }
            rows.forEach { db.records().delete(it.tableId, it.id) }
            // Remembered, so a photo whose EXIF scrub was still running is refused when it arrives (M5).
            db.state().put(SyncStateEntity(DISCARDED_PREFIX + draftId, "1"))
            if (rows.isNotEmpty()) bumpDataVersion()
            rows
        }
        removed.forEach { files.newPhotoFile(projectId, it.id).delete() }
    }

    override suspend fun saveDefect(draft: DefectDraft): CaptureResult = refusable {
        val projectId = activeProjectId()
        val days = ChronoUnit.DAYS.between(now(), draft.deadline)
        transaction {
            requireProject(projectId)
            val photos = draftPhotos(projectId, draft.id)
            val deadlineLabel = "Frist " + DeadlineMath.label(draft.deadline, 0)
            val count = photos.size.takeIf { it > 0 }
            val defect = Defect(
                id = draft.id,
                tradeId = draft.tradeId,
                trade = tradeText(draft.tradeId),
                title = draft.title,
                deadline = draft.deadline.toString(),
                deadlineLabel = deadlineLabel,
                dueLabel = DueLabels.dueLabel(days),
                urgency = DueLabels.urgency(days),
                meta = defectMeta(deadlineLabel, count ?: 0),
                photos = count,
                severity = draft.severity,
                description = draft.description,
                elementId = draft.elementId,
                responsible = draft.responsible,
                notifyByEmail = draft.notifyByEmail,
            )
            val changes = LinkedHashMap(FixtureJson.encodeToJsonElement(Defect.serializer(), defect).jsonObject)
            draft.stepKey?.let { changes["stepKey"] = JsonPrimitive(it) }
            changes["origin"] = JsonPrimitive(ORIGIN_APP)
            put(SyncTable.Defects, draft.id, projectId, changes, nextSortKey(SyncTable.Defects, projectId))
            for ((row, fields) in photos) {
                val fileId = fields["fileId"].asContent() ?: row.id
                enqueueUpload(
                    SyncBucket.Photos, fileId, projectId, files.relative(files.newPhotoFile(projectId, fileId)),
                    remoteName(projectId, "photos", fileId, "jpg"), "image/jpeg", fields["sha256"].asContent().orEmpty(),
                )
                enqueueUpsert(SyncTable.Photos, row.id, projectId)
            }
            enqueueUpsert(SyncTable.Defects, draft.id, projectId)
            bumpDataVersion()
        }
        onOutboxChanged()
        CaptureResult.Ok(draft.id)
    }

    override suspend fun saveSignOff(capture: SignOffCapture, protocol: ExportedProtocol): CaptureResult =
        refusable { created ->
            created += protocol.file
            if (capture.strokes.strokes.isEmpty()) return@refusable CaptureResult.Refused(CaptureRefusal.EmptySignature)
            val doc = protocol.doc
            val projectId = doc.projectId
            val path = files.relative(protocol.file)
            val signatureId = newId("sg_")
            // MA-16a: the craftsman's signature, when they signed on this device.
            val craftsman = capture.craftsmanCapture()
            val craftsmanId = newId("sg_")
            var existingProtocol: String? = null
            val known = transaction {
                // A created project's inspection has the id `<projectId>.<tradeId>` (like its trades) and starts with its sign-off.
                val created = tradeRow(projectId, capture.inspectionId)?.id?.takeIf { it == RemoteIds.composite(projectId, capture.inspectionId) }
                val rowId = created ?: capture.inspectionId
                if (created != null && db.records().get(SyncTable.Inspections.id, created) == null) {
                    val open = if (doc.defects.isEmpty()) "" else " · ${de.baupilot.app.LiveStatus.defectLabel(doc.defects.size)} offen"
                    put(
                        SyncTable.Inspections, created, projectId,
                        mapOf(
                            "tradeId" to JsonPrimitive(doc.tradeId),
                            "name" to JsonPrimitive(doc.tradeName),
                            "sub" to JsonPrimitive("abgenommen ${doc.createdLocal.take(10)}$open"),
                            "status" to JsonPrimitive(if (doc.defects.isEmpty()) "accepted" else "reserved"),
                            "route" to JsonPrimitive("inspection/${doc.tradeId}"),
                        ),
                        nextSortKey(SyncTable.Inspections, projectId),
                    )
                }
                val inspection = db.records().get(SyncTable.Inspections.id, rowId)
                if (inspection == null || inspection.deleted || inspection.projectId != projectId) {
                    return@transaction false
                }
                // Signed already (e.g. the first sign-off finished while its screen was recreated): nothing more is written.
                val fields = Converters.stringToFields(inspection.fields)
                val signedId = fields["protocolId"].asContent()
                if (!fields["signedAt"].asContent().isNullOrBlank() && !signedId.isNullOrBlank()) {
                    existingProtocol = signedId
                    return@transaction true
                }
                put(
                    SyncTable.Signatures, signatureId, projectId,
                    mapOf(
                        "inspectionId" to JsonPrimitive(capture.inspectionId),
                        "role" to JsonPrimitive("owner"),
                        "name" to JsonPrimitive(capture.signerName),
                        "strokes" to strokesJson(capture),
                        "signedAt" to JsonPrimitive(doc.createdAt),
                    ),
                )
                craftsman?.let { signer ->
                    put(
                        SyncTable.Signatures, craftsmanId, projectId,
                        mapOf(
                            "inspectionId" to JsonPrimitive(capture.inspectionId),
                            "role" to JsonPrimitive("craftsman"),
                            "name" to JsonPrimitive(signer.signerName),
                            "strokes" to strokesJson(signer),
                            "signedAt" to JsonPrimitive(doc.createdAt),
                        ),
                    )
                    enqueueUpsert(SyncTable.Signatures, craftsmanId, projectId)
                }
                put(
                    SyncTable.Protocols, doc.protocolId, projectId,
                    mapOf(
                        "inspectionId" to JsonPrimitive(capture.inspectionId),
                        "fileId" to JsonPrimitive(doc.protocolId),
                        "fileSha256" to JsonPrimitive(protocol.fileSha256),
                        "contentSha256" to JsonPrimitive(protocol.contentSha256),
                        "contentJson" to JsonPrimitive(protocol.contentJson),
                        "createdAt" to JsonPrimitive(doc.createdAt),
                    ),
                )
                put(
                    SyncTable.Inspections, rowId, projectId,
                    mapOf("signedAt" to JsonPrimitive(doc.createdAt), "protocolId" to JsonPrimitive(doc.protocolId)),
                )
                enqueueUpload(
                    SyncBucket.Pdfs, doc.protocolId, projectId, path,
                    remoteName(projectId, "protocols", doc.protocolId, "pdf"), PDF_MIME, protocol.fileSha256,
                )
                enqueueUpsert(SyncTable.Signatures, signatureId, projectId)
                enqueueUpsert(SyncTable.Protocols, doc.protocolId, projectId)
                enqueueUpsert(SyncTable.Inspections, rowId, projectId)
                bumpDataVersion()
                true
            }
            if (!known) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
            existingProtocol?.let { signed ->
                if (signed != doc.protocolId) protocol.file.delete()
                return@refusable CaptureResult.Ok(signed)
            }
            onOutboxChanged()
            CaptureResult.Ok(doc.protocolId)
        }

    override suspend fun importDocument(source: ImportSource, request: ImportRequest): CaptureResult = refusable { created ->
        val projectId = activeProjectId()
        val (stored, refusal) = storeDocumentFile(projectId, source, created)
        if (stored == null) return@refusable CaptureResult.Refused(refusal ?: CaptureRefusal.StorageFailed)
        val day = DeadlineMath.label(LocalDate.ofInstant(stored.importedAt, BERLIN), 0)
        // docs/ux-review-2-scannen.md SC-5: „Scan TT.MM.JJJJ“ / „Foto TT.MM.JJJJ“, else the file name.
        // docs/ux-review-3.md UX3-5: a step's document keeps the title it asks for („Heizplan“).
        val title = request.title ?: request.label?.let { "$it $day" } ?: titleOf(source.displayName)
        transaction {
            requireProject(projectId)
            putDocument(projectId, stored, request.kind, request.tradeId, title)
            bumpDataVersion()
        }
        onOutboxChanged()
        CaptureResult.Ok(stored.id)
    }

    /** A checked PDF copied to `documents/<id>.pdf` of [projectId], not yet in the database. */
    private class StoredPdf(val id: String, val file: File, val sha: String, val size: Long, val importedAt: java.time.Instant)

    /** Copies [source] (`%PDF-`, at most 50 MB) into the project; the [CaptureRefusal] instead when it is refused. */
    private fun storeDocumentFile(projectId: String, source: ImportSource, created: MutableList<File>): Pair<StoredPdf?, CaptureRefusal?> {
        val id = newId("dc_")
        val target = files.documentFile(projectId, id)
        val temp = File(target.parentFile, "$id.part")
        created += temp
        created += target
        copyPdf(source, temp)?.let { return null to it }
        if (!temp.renameTo(target)) throw IOException("Cannot move ${temp.name} to ${target.name}")
        return StoredPdf(id, target, files.sha256(target), target.length(), clock.instant()) to null
    }

    /** The `documents` row of [stored], its upload into `pdfs` and its outbox entry; inside a transaction. */
    private suspend fun putDocument(projectId: String, stored: StoredPdf, kind: String, tradeId: String?, title: String) {
        val item = DocumentItem(
            id = stored.id,
            kind = kind,
            tradeId = tradeId,
            title = title,
            meta = PlatformText(null, "PDF · " + DeadlineMath.label(LocalDate.ofInstant(stored.importedAt, BERLIN), 0)),
        )
        val changes = LinkedHashMap(FixtureJson.encodeToJsonElement(DocumentItem.serializer(), item).jsonObject)
        changes["fileId"] = JsonPrimitive(stored.id)
        changes["fileSha256"] = JsonPrimitive(stored.sha)
        changes["sizeBytes"] = JsonPrimitive(stored.size)
        changes["origin"] = JsonPrimitive(ORIGIN_IMPORT)
        changes["importedAt"] = JsonPrimitive(stored.importedAt.toString())
        put(SyncTable.Documents, stored.id, projectId, changes, nextSortKey(SyncTable.Documents, projectId))
        enqueueUpload(
            SyncBucket.Pdfs, stored.id, projectId, files.relative(stored.file),
            remoteName(projectId, "documents", stored.id, "pdf"), PDF_MIME, stored.sha,
        )
        enqueueUpsert(SyncTable.Documents, stored.id, projectId)
    }

    override suspend fun ensureMember(userId: String, role: String) {
        val projectId = try {
            activeProjectId()
        } catch (e: RepositoryException.NoProject) {
            return
        }
        val id = "m_" + ProtocolHash.sha256Hex("$projectId/$userId".toByteArray(Charsets.UTF_8)).take(32)
        val changed = try {
            transaction { ensureMemberIn(projectId, id, userId, role) }
        } catch (e: RepositoryException.NoProject) {
            false
        }
        if (changed) onOutboxChanged()
    }

    private suspend fun ensureMemberIn(projectId: String, id: String, userId: String, role: String): Boolean {
        requireProject(projectId)
        val existing = db.records().get(SyncTable.Members.id, id)
        val fields = existing?.takeIf { !it.deleted }?.let { Converters.stringToFields(it.fields) }
        if (fields != null && fields["userId"].asContent() == userId && fields["role"].asContent() == role) return false
        put(SyncTable.Members, id, projectId, mapOf("userId" to JsonPrimitive(userId), "role" to JsonPrimitive(role)))
        enqueueUpsert(SyncTable.Members, id, projectId)
        bumpDataVersion()
        return true
    }

    override suspend fun resolveDefect(defectId: String, userId: String?, on: LocalDate?, photoId: String?, photo: File?): CaptureResult = refusable { created ->
        val projectId = activeProjectId()
        // MA-22c: an earlier „Behoben am“ is stored at noon of that day (Europe/Berlin); today keeps the moment.
        val now = (if (on == null || on == now()) clock.instant() else on.atTime(12, 0).atZone(BERLIN).toInstant()).toString()
        // FE-7: the photo of the fix, prepared like [addPhoto] (EXIF location removed, hashed, inside the project).
        val shot = if (photoId != null && photo != null) {
            created += photo
            if (!photo.isFile || photo.length() == 0L) return@refusable CaptureResult.Refused(CaptureRefusal.StorageFailed)
            ExifScrubber.stripLocation(photo)
            val path = try {
                files.relative(photo)
            } catch (e: IllegalArgumentException) {
                return@refusable CaptureResult.Refused(CaptureRefusal.StorageFailed)
            }
            if (!path.startsWith("projects/$projectId/")) return@refusable CaptureResult.Refused(CaptureRefusal.StorageFailed)
            Triple(photoId, path, files.sha256(photo))
        } else {
            null
        }
        val known = transaction {
            requireProject(projectId)
            val row = db.records().get(SyncTable.Defects.id, defectId)
            if (row == null || row.deleted || row.projectId != projectId) return@transaction false
            val changes = linkedMapOf<String, JsonElement>("status" to JsonPrimitive(STATUS_RESOLVED), "resolvedAt" to JsonPrimitive(now))
            userId?.let { changes["resolvedBy"] = JsonPrimitive(it) }
            if (shot != null && photo != null) {
                val (id, path, sha) = shot
                put(
                    SyncTable.Photos, id, projectId,
                    mapOf(
                        "ownerTable" to JsonPrimitive(SyncTable.Defects.id),
                        "ownerId" to JsonPrimitive(defectId),
                        "fileId" to JsonPrimitive(id),
                        "sha256" to JsonPrimitive(sha),
                        "takenAt" to JsonPrimitive(clock.instant().toString()),
                        "bytes" to JsonPrimitive(photo.length()),
                    ),
                    sortKey = nextSortKey(SyncTable.Photos, projectId),
                )
                enqueueUpload(SyncBucket.Photos, id, projectId, path, remoteName(projectId, "photos", id, "jpg"), "image/jpeg", sha)
                enqueueUpsert(SyncTable.Photos, id, projectId)
                changes["resolvedPhotoId"] = JsonPrimitive(id)
            }
            put(SyncTable.Defects, defectId, projectId, changes)
            enqueueUpsert(SyncTable.Defects, defectId, projectId)
            bumpDataVersion()
            true
        }
        if (!known) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        onOutboxChanged()
        CaptureResult.Ok(defectId)
    }

    override suspend fun queueMail(kind: String, refId: String, firmId: String, userId: String?): CaptureResult = refusable {
        require(kind in MAIL_KINDS) { "Unknown mail kind $kind" }
        val projectId = activeProjectId()
        val id = newId("og_")
        transaction {
            requireProject(projectId)
            putMail(id, projectId, kind, refId, firmId, userId)
            bumpDataVersion()
        }
        onOutboxChanged()
        CaptureResult.Ok(id)
    }

    private suspend fun putMail(id: String, projectId: String, kind: String, refId: String, firmId: String, userId: String?) {
        put(
            SyncTable.Outgoing, id, projectId,
            mapOf(
                "kind" to JsonPrimitive(kind),
                "refId" to JsonPrimitive(refId),
                "firmId" to JsonPrimitive(firmId),
                "createdBy" to JsonPrimitive(userId.orEmpty()),
            ),
        )
        enqueueUpsert(SyncTable.Outgoing, id, projectId)
    }

    override suspend fun markNotificationsRead(ids: Collection<String>): CaptureResult = refusable {
        val projectId = activeProjectId()
        val now = clock.instant().toString()
        val changed = transaction {
            requireProject(projectId)
            var count = 0
            for (id in ids.toSet()) {
                val row = db.records().get(SyncTable.Notifications.id, id) ?: continue
                if (row.deleted || row.projectId != projectId) continue
                if (Converters.stringToFields(row.fields)["readAt"].asContent() != null) continue
                put(SyncTable.Notifications, id, projectId, mapOf("readAt" to JsonPrimitive(now), "unread" to JsonPrimitive(false)))
                enqueueUpsert(SyncTable.Notifications, id, projectId)
                count++
            }
            if (count > 0) bumpDataVersion()
            count
        }
        if (changed > 0) onOutboxChanged()
        CaptureResult.Ok(changed.toString())
    }

    override suspend fun awardOffer(offerId: String, userId: String?): CaptureResult = refusable {
        val projectId = activeProjectId()
        val now = clock.instant().toString()
        val offers = offers(null)
        val offer = offers.firstOrNull { it.id == offerId } ?: return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        val states = offerStates()
        transaction {
            requireProject(projectId)
            // The other offers stay as they are (the owner's decision of 15.12.2026); only an earlier award is reopened.
            for (other in offers.filter { it.tradeId == offer.tradeId }) {
                val changes = when {
                    other.id == offerId -> mapOf("state" to JsonPrimitive(STATE_AWARDED), "awardedAt" to JsonPrimitive(now))
                    states[other.id] == STATE_AWARDED -> mapOf("state" to JsonPrimitive(STATE_OPEN))
                    else -> continue
                }
                put(SyncTable.Offers, other.id, projectId, changes)
                enqueueUpsert(SyncTable.Offers, other.id, projectId)
            }
            // The row id of a created project's trade is `<projectId>.<tradeId>`.
            tradeRow(projectId, offer.tradeId)?.let { trade ->
                put(SyncTable.Trades, trade.id, projectId, mapOf("statusLabel" to JsonPrimitive(DocumentDetails.AWARDED)))
                enqueueUpsert(SyncTable.Trades, trade.id, projectId)
            }
            offer.firmId?.let { putMail(newId("og_"), projectId, "award", offerId, it, userId) }
            bumpDataVersion()
        }
        onOutboxChanged()
        CaptureResult.Ok(offerId)
    }

    override suspend fun updateDocument(documentId: String, tradeId: String?, kind: String?): CaptureResult = refusable {
        require(kind == null || kind in DOCUMENT_KINDS) { "Unknown document kind $kind" }
        val projectId = activeProjectId()
        val changes = linkedMapOf<String, JsonElement>()
        tradeId?.let { changes["tradeId"] = JsonPrimitive(it) }
        kind?.let { changes["kind"] = JsonPrimitive(it) }
        if (changes.isEmpty()) return@refusable CaptureResult.Ok(documentId)
        val known = transaction {
            requireProject(projectId)
            val row = db.records().get(SyncTable.Documents.id, documentId)
            if (row == null || row.deleted || row.projectId != projectId) return@transaction false
            put(SyncTable.Documents, documentId, projectId, changes)
            enqueueUpsert(SyncTable.Documents, documentId, projectId)
            bumpDataVersion()
            true
        }
        if (!known) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        onOutboxChanged()
        CaptureResult.Ok(documentId)
    }

    override suspend fun saveDocumentDetails(documentId: String, details: DocumentDetails, withOffer: Boolean): CaptureResult = refusable {
        require(details.kind in DOCUMENT_KINDS) { "Unknown document kind ${details.kind}" }
        val projectId = activeProjectId()
        val amount = Money.parse(details.amount)?.let(Money::format)
        val firms = firms()
        fun text(value: String?): JsonElement = value?.let(::JsonPrimitive) ?: JsonNull
        val known = transaction {
            requireProject(projectId)
            val document = db.records().get(SyncTable.Documents.id, documentId)
            if (document == null || document.deleted || document.projectId != projectId) return@transaction false
            put(
                SyncTable.Documents, documentId, projectId,
                mapOf("kind" to JsonPrimitive(details.kind), "tradeId" to text(details.tradeId), "amount" to text(amount)),
            )
            enqueueUpsert(SyncTable.Documents, documentId, projectId)
            if (withOffer) {
                val offer = db.records().list(SyncTable.Offers.id, projectId).firstOrNull { row ->
                    !row.deleted && Converters.stringToFields(row.fields)["documentId"].asContent() == documentId
                }
                val changes = LinkedHashMap<String, JsonElement>()
                var id = offer?.id
                if (details.kind == "offer" && details.tradeId != null) {
                    val stored = Converters.stringToFields(document.fields)
                    val firm = details.firm.trim().ifEmpty { stored["title"].asContent() ?: "Angebot" }
                    changes["tradeId"] = JsonPrimitive(details.tradeId)
                    changes["firm"] = JsonPrimitive(firm.take(FIRM_MAX))
                    changes["price"] = JsonPrimitive(amount ?: DocumentDetails.MISSING_PRICE)
                    changes["firmId"] = text(firms.firstOrNull { it.name.equals(firm, ignoreCase = true) }?.id)
                    if (id == null) {
                        id = "of_" + documentId.removePrefix("dc_")
                        val received = try {
                            stored["importedAt"].asContent()?.let { LocalDate.ofInstant(Instant.parse(it), BERLIN) }
                        } catch (e: DateTimeException) {
                            null
                        }
                        changes["id"] = JsonPrimitive(id)
                        changes["documentId"] = JsonPrimitive(documentId)
                        changes["best"] = JsonPrimitive(false)
                        changes["pending"] = JsonPrimitive(false)
                        changes["meta"] = JsonPrimitive(received?.let { "PDF · eingegangen " + DeadlineMath.label(it, 0) } ?: "PDF")
                    }
                } else if (id != null) {
                    // No longer an offer of a trade: without a trade no screen lists it.
                    changes["tradeId"] = JsonPrimitive("")
                }
                if (id != null && changes.isNotEmpty()) {
                    put(SyncTable.Offers, id, projectId, changes, nextSortKey(SyncTable.Offers, projectId))
                    enqueueUpsert(SyncTable.Offers, id, projectId)
                }
            }
            bumpDataVersion()
            true
        }
        if (!known) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        onOutboxChanged()
        CaptureResult.Ok(documentId)
    }

    /** The photos taken so far for the defect [draftId]. */
    suspend fun draftPhotoCount(draftId: String): Int = storage { draftPhotos(activeProjectId(), draftId).size }

    /** docs/eigene-pruefpunkte.md: the photo files taken so far for the defect [draftId] (null: no file on this device). */
    suspend fun draftPhotoFiles(draftId: String): List<File?> = storage {
        val projectId = activeProjectId()
        draftPhotos(projectId, draftId).map { (row, fields) -> photoFileOrNull(projectId, fields["fileId"].asContent() ?: row.id) }
    }

    /**
     * docs/eigene-pruefpunkte.md „Löschen“, and leaving a new point unsaved ([onlyDraft]): the step row of [stepKey] and
     * its photos become tombstones (queued, so a synced point disappears elsewhere too). [onlyDraft] keeps a point
     * that has a status. False when nothing was removed.
     */
    suspend fun deleteOwnPoint(stepKey: String, onlyDraft: Boolean): Boolean {
        val projectId = try {
            activeProjectId()
        } catch (e: RepositoryException.NoProject) {
            return false
        }
        val stepId = StepKeys.recordId(projectId, stepKey)
        val removed = transaction {
            val step = db.records().get(SyncTable.Steps.id, stepId)?.takeIf { !it.deleted } ?: return@transaction null
            if (onlyDraft && Converters.stringToFields(step.fields)["status"].asContent() != null) return@transaction null
            val photos = db.records().list(SyncTable.Photos.id, projectId).filter { row ->
                !row.deleted && Converters.stringToFields(row.fields).let {
                    it["ownerTable"].asContent() == SyncTable.Steps.id && it["ownerId"].asContent() == stepId
                }
            }
            for (row in photos + step) {
                db.records().upsert(Converters.toEntity(FieldMerge.touch(Converters.toRecord(row), emptyMap(), stamps.next(), deleted = true)))
                enqueueUpsert(SyncTable.entries.first { it.id == row.tableId }, row.id, projectId)
            }
            bumpDataVersion()
            photos.map { it.id }
        } ?: return false
        removed.forEach { photoFileOrNull(projectId, it)?.delete() }
        onOutboxChanged()
        return true
    }

    private fun photoFileOrNull(projectId: String, fileId: String): File? = try {
        files.resolve("projects/$projectId/photos/$fileId.jpg").takeIf { it.isFile }
    } catch (e: IllegalArgumentException) {
        null
    }

    override suspend fun documentFile(documentId: String): File? = storage {
        val row = db.records().get(SyncTable.Documents.id, documentId)?.takeIf { !it.deleted } ?: return@storage null
        val fileId = Converters.stringToFields(row.fields)["fileId"].asContent() ?: return@storage null
        files.documentFile(row.projectId, fileId).takeIf { it.isFile }
    }

    override suspend fun documentFiles(): Set<String> =
        storage { db.records().list(SyncTable.Documents.id, activeProjectId()) }
            .filter { !it.deleted && Converters.stringToFields(it.fields)["fileId"].asContent() != null }
            .map { it.id }
            .toSet()

    override suspend fun deleteProject(projectId: String): CaptureResult = refusable {
        val known = transaction {
            val project = db.records().get(SyncTable.Projects.id, projectId)
            if (project == null || project.deleted) return@transaction false
            removeProjectRows(projectId)
            db.outbox().insert(
                OutboxEntity(
                    kind = OutboxKind.DELETE_PROJECT,
                    tableId = null,
                    rowId = projectId,
                    projectId = projectId,
                    payload = "{}",
                    state = OutboxState.PENDING,
                    attempts = 0,
                    lastError = null,
                    createdAt = clock.millis(),
                ),
            )
            true
        }
        if (!known) return@refusable CaptureResult.Refused(CaptureRefusal.UnknownProject)
        onOutboxChanged()
        removeProjectFiles(projectId)
        CaptureResult.Ok(projectId)
    }

    /** Like [deleteProject] but enqueues nothing: the project was already deleted remotely (D19). */
    internal suspend fun purgeProject(projectId: String) {
        transaction { removeProjectRows(projectId) }
        removeProjectFiles(projectId)
    }

    private suspend fun removeProjectRows(projectId: String) {
        db.records().deleteProject(projectId)
        db.outbox().deleteForProject(projectId)
        bumpDataVersion()
    }

    /** A failure here is left to the startup `sweepOrphans`: no record references the directory any more (I9). */
    private fun removeProjectFiles(projectId: String) {
        try {
            files.deleteProject(projectId)
        } catch (e: IllegalArgumentException) {
            Log.w(TAG, "Cannot delete the files of $projectId: ${e.message}")
        }
    }

    /**
     * Runs a write that returns a [CaptureResult]. Files added to `created` are deleted when the write is refused or
     * fails (I3, I4); a storage failure is a refusal, not an exception.
     */
    private suspend fun refusable(block: suspend (MutableList<File>) -> CaptureResult): CaptureResult {
        val created = ArrayList<File>()
        val result = try {
            block(created)
        } catch (e: RepositoryException.NoProject) {
            CaptureResult.Refused(CaptureRefusal.UnknownProject)
        } catch (e: RepositoryException) {
            CaptureResult.Refused(CaptureRefusal.StorageFailed)
        } catch (e: IOException) {
            CaptureResult.Refused(CaptureRefusal.StorageFailed)
        } catch (e: SecurityException) {
            CaptureResult.Refused(CaptureRefusal.StorageFailed)
        } catch (e: IllegalArgumentException) {
            CaptureResult.Refused(CaptureRefusal.StorageFailed)
        }
        if (result is CaptureResult.Refused) created.forEach { it.delete() }
        return result
    }

    private suspend fun <T> transaction(block: suspend () -> T): T = storage { db.withTransaction { block() } }

    /** Writes [changes] to the record with one fresh stamp for all of them; a new record gets [sortKey] and [projectId]. */
    private suspend fun put(
        table: SyncTable,
        id: String,
        projectId: String,
        changes: Map<String, JsonElement>,
        sortKey: Long = 0L,
    ) {
        val base = db.records().get(table.id, id)?.let(Converters::toRecord)
            ?: SyncRecord(table, id, projectId, sortKey, JsonObject(emptyMap()), emptyMap(), deleted = false)
        // A write to a tombstoned record brings it back (a later stamp for `deleted` wins the merge).
        db.records().upsert(Converters.toEntity(FieldMerge.touch(base, changes, stamps.next(), deleted = if (base.deleted) false else null)))
    }

    private suspend fun nextSortKey(table: SyncTable, projectId: String): Long =
        (db.records().list(table.id, projectId).maxOfOrNull { it.sortKey } ?: -1L) + 1L

    private suspend fun enqueueUpsert(table: SyncTable, id: String, projectId: String) =
        db.outbox().enqueueUpsert(table.id, id, projectId, clock.millis())

    private suspend fun enqueueUpload(
        bucket: SyncBucket,
        fileId: String,
        projectId: String,
        path: String,
        name: String,
        mime: String,
        sha256: String,
    ) {
        val payload = JsonObject(
            mapOf(
                "bucket" to JsonPrimitive(bucket.id),
                "fileId" to JsonPrimitive(fileId),
                "path" to JsonPrimitive(path),
                "name" to JsonPrimitive(name),
                "mime" to JsonPrimitive(mime),
                "sha256" to JsonPrimitive(sha256),
            ),
        )
        db.outbox().insert(
            OutboxEntity(
                kind = OutboxKind.UPLOAD_FILE,
                tableId = null,
                rowId = fileId,
                projectId = projectId,
                payload = payload.toString(),
                state = OutboxState.PENDING,
                attempts = 0,
                lastError = null,
                createdAt = clock.millis(),
            ),
        )
    }

    private suspend fun bumpDataVersion() {
        val current = db.state().get(DATA_VERSION_KEY)?.toLongOrNull() ?: 0L
        db.state().put(SyncStateEntity(DATA_VERSION_KEY, (current + 1).toString()))
    }

    /** Photo records of a defect draft (`ownerTable = defects`, `ownerId = draftId`) with their fields. */
    private suspend fun draftPhotos(projectId: String, draftId: String): List<Pair<RecordEntity, JsonObject>> =
        db.records().list(SyncTable.Photos.id, projectId).filter { !it.deleted }.mapNotNull { row ->
            val fields = try {
                Converters.stringToFields(row.fields)
            } catch (e: SerializationException) {
                return@mapNotNull null
            }
            if (fields["ownerTable"].asContent() == SyncTable.Defects.id && fields["ownerId"].asContent() == draftId) {
                row to fields
            } else {
                null
            }
        }

    /** The trade text of an existing defect of that trade, else the fixture convention (`Rohbau` / `ROHBAU`). */
    private suspend fun tradeText(tradeId: String): PlatformText {
        decodeRecords(SyncTable.Defects, Defect.serializer()).firstOrNull { it.value.tradeId == tradeId }
            ?.let { return it.value.trade }
        val name = decodeRecords(SyncTable.Trades, Trade.serializer()).firstOrNull { it.value.id == tradeId }?.value?.name
            ?: tradeId
        return PlatformText(name, name.uppercase(Locale.GERMAN))
    }

    private fun strokesJson(capture: SignOffCapture): JsonObject {
        val strokes = capture.strokes
        return JsonObject(
            mapOf(
                "w" to JsonPrimitive(strokes.bounds.width.toShortDouble()),
                "h" to JsonPrimitive(strokes.bounds.height.toShortDouble()),
                "strokes" to JsonArray(
                    strokes.strokes.map { stroke ->
                        JsonArray(stroke.flatMap { listOf(it.x, it.y) }.map { JsonPrimitive(it.toShortDouble()) })
                    },
                ),
            ),
        )
    }

    /** The decimal a float prints as, so `12.3f` becomes `12.3` (the same form the protocol PDF hashes). */
    private fun Float.toShortDouble(): Double = toString().toDouble()

    /** Copies [source] into [temp]; returns the refusal when it is not a PDF or exceeds 50 MiB, `null` when copied. */
    private fun copyPdf(source: ImportSource, temp: File): CaptureRefusal? = source.open().use copy@{ input ->
        val header = ByteArray(PDF_MAGIC.size)
        var read = 0
        while (read < header.size) {
            val n = input.read(header, read, header.size - read)
            if (n < 0) break
            read += n
        }
        if (read < header.size || !header.contentEquals(PDF_MAGIC)) return@copy CaptureRefusal.NotPdf
        temp.outputStream().use { out ->
            out.write(header)
            var total = header.size.toLong()
            val buffer = ByteArray(COPY_BUFFER)
            while (true) {
                val n = input.read(buffer)
                if (n < 0) break
                total += n
                if (total > MAX_IMPORT_BYTES) return@copy CaptureRefusal.TooLarge
                out.write(buffer, 0, n)
            }
        }
        null
    }

    private fun titleOf(displayName: String?): String {
        val trimmed = displayName?.trim().orEmpty()
        val bare = (if (trimmed.endsWith(".pdf", ignoreCase = true)) trimmed.dropLast(4) else trimmed).trim()
        return bare.take(TITLE_MAX).ifEmpty { "Dokument" }
    }

    /** The stored file name `<projectId>/<kind>/<id>.<ext>`: the project-cleanup backstop matches on the `<projectId>/` prefix. */
    private fun remoteName(projectId: String, kind: String, id: String, ext: String) = "$projectId/$kind/$id.$ext"

    /** Inside a transaction: the project must still exist; a purge or delete that ran in between refuses the write (M6). */
    private suspend fun requireProject(projectId: String) {
        val project = db.records().get(SyncTable.Projects.id, projectId)
        if (project == null || project.deleted) throw RepositoryException.NoProject()
    }

    private fun defectMeta(deadlineLabel: String, photos: Int): String = when {
        photos <= 0 -> deadlineLabel
        photos == 1 -> "$deadlineLabel · 1 Foto"
        else -> "$deadlineLabel · $photos Fotos"
    }

    private fun newId(prefix: String): String = prefix + UUID.randomUUID().toString().replace("-", "")

    private class Decoded<T>(val key: String, val fields: JsonObject, val fixtureFields: JsonObject, val value: T)

    private fun source(): FixtureSource {
        val text = fixtureJson()
        cachedSource?.takeIf { it.text == text }?.let { return it }
        return FixtureSource(text).also { cachedSource = it }
    }

    /** S1/N3: the chosen project while it exists, else the first one (also after the chosen one was removed). */
    private suspend fun activeProjectId(): String = storage {
        val ids = db.records().projectIds()
        db.state().get(ACTIVE_PROJECT_KEY)?.takeIf { it in ids } ?: ids.firstOrNull()
    } ?: throw RepositoryException.NoProject()

    /** N3 „Bauvorhaben wechseln“: the screens reload for [projectId]; an unknown id is ignored. */
    suspend fun setActiveProject(projectId: String) {
        val changed = transaction {
            if (projectId !in db.records().projectIds()) return@transaction false
            db.state().put(SyncStateEntity(ACTIVE_PROJECT_KEY, projectId))
            bumpDataVersion()
            true
        }
        if (!changed) Log.w(TAG, "No project $projectId to switch to")
    }

    /** S1: an accepted invitation names the project before the sync brings it; it becomes active once it is here. */
    suspend fun preselectProject(projectId: String) {
        storage { db.state().put(SyncStateEntity(ACTIVE_PROJECT_KEY, projectId)) }
    }

    /** N3: every local project with the user's role in it (their member row) and the active one marked. */
    suspend fun projects(userId: String?): List<ProjectSummary> {
        val active = try {
            activeProjectId()
        } catch (e: RepositoryException.NoProject) {
            return emptyList()
        }
        return storage {
            db.records().projectIds().map { id ->
                val fields = db.records().get(SyncTable.Projects.id, id)?.let { Converters.stringToFields(it.fields) }
                val name = fields?.get("name").asContent()?.takeIf { it.isNotBlank() }
                val title = name ?: listOfNotNull(fields?.get("buildingType").asContent(), fields?.get("address").asContent())
                    .filter { it.isNotBlank() }.joinToString(" ").ifEmpty { id }
                val role = db.records().list(SyncTable.Members.id, id).firstNotNullOfOrNull { row ->
                    val member = Converters.stringToFields(row.fields)
                    member["role"].asContent().takeIf { !row.deleted && userId != null && member["userId"].asContent() == userId }
                }
                ProjectSummary(id, title, fields?.get("constructionStart").asContent().orEmpty(), role, id == active)
            }
        }
    }

    /**
     * N3 „Bauvorhaben anlegen“, after the server created the project (S1): the project record, the 11 standard trades
     * of the fixture as a plan (all „geplant“, no labels, no detail; decision M10A-D17) and the user's member row; the
     * new project becomes the active one. Trade rows are `<projectId>.<tradeId>`, since row ids are unique per table.
     */
    suspend fun createProject(
        projectId: String,
        project: NewProject,
        userId: String?,
        role: String?,
        account: de.baupilot.backend.AccountInfo? = null,
    ) {
        val fixture = source().fixture
        // M10 A-P8: the signed-in account owns the project; without one the active project's owner, then the fixture's.
        val owner = account?.let {
            val name = it.name.ifBlank { it.email }
            de.baupilot.data.Owner(name, de.baupilot.app.initialsOf(name), it.email, de.baupilot.backend.ProjectRole.Bauherr.label)
        } ?: try {
            project().owner
        } catch (e: RepositoryException.NoProject) {
            fixture.project.owner
        }
        val first = fixture.trades.minByOrNull { it.phase }
        transaction {
            val fields = linkedMapOf<String, JsonElement>(
                "id" to JsonPrimitive(projectId),
                "name" to JsonPrimitive(project.name),
                "buildingType" to JsonPrimitive(project.name),
                "address" to JsonPrimitive(project.address),
                "constructionStart" to JsonPrimitive(project.constructionStart),
                "moveIn" to JsonPrimitive(""),
                "construction" to JsonPrimitive(project.construction),
                "phase" to FixtureJson.encodeToJsonElement(
                    de.baupilot.data.Phase.serializer(),
                    de.baupilot.data.Phase(current = 1, total = fixture.trades.size, tradeId = first?.id.orEmpty(), progressPercent = 0),
                ),
                "unreadNotifications" to JsonPrimitive(0),
                "owner" to FixtureJson.encodeToJsonElement(de.baupilot.data.Owner.serializer(), owner),
            )
            put(SyncTable.Projects, projectId, projectId, fields)
            enqueueUpsert(SyncTable.Projects, projectId, projectId)
            fixture.trades.sortedBy { it.phase }.forEachIndexed { index, trade ->
                val plan = trade.copy(scheduleState = "planned", askNow = false, weekLabel = null, statusLabel = null, detail = null)
                val rowId = RemoteIds.composite(projectId, trade.id)
                put(SyncTable.Trades, rowId, projectId, FixtureJson.encodeToJsonElement(Trade.serializer(), plan).jsonObject, index.toLong())
                enqueueUpsert(SyncTable.Trades, rowId, projectId)
            }
            if (userId != null && role != null) {
                val id = "m_" + ProtocolHash.sha256Hex("$projectId/$userId".toByteArray(Charsets.UTF_8)).take(32)
                put(SyncTable.Members, id, projectId, mapOf("userId" to JsonPrimitive(userId), "role" to JsonPrimitive(role)))
                enqueueUpsert(SyncTable.Members, id, projectId)
            }
            db.state().put(SyncStateEntity(KNOWN_PREFIX + projectId, "1"))
            db.state().put(SyncStateEntity(ACTIVE_PROJECT_KEY, projectId))
            bumpDataVersion()
        }
        onOutboxChanged()
    }

    /**
     * The live, decodable records of [table]; [reject] returns the reason a record that decodes must still be left out
     * because a screen could not show it (I17). Rejected and undecodable records are counted in [skippedRecords].
     */
    private suspend fun <T> decodeRecords(
        table: SyncTable,
        serializer: KSerializer<T>,
        reject: (Decoded<T>) -> String? = { null },
    ): List<Decoded<T>> {
        val projectId = activeProjectId()
        val rows = storage { db.records().list(table.id, projectId) }
        val allowed = SyncSchema.tables.getValue(table).fixtureFields.keys
        return rows.mapNotNull { row ->
            val key = "${row.tableId}/${row.id}"
            if (row.deleted) {
                skipped.remove(key)
                return@mapNotNull null
            }
            try {
                val fields = Converters.stringToFields(row.fields)
                val fixtureFields = JsonObject(fields.filterKeys { it in allowed })
                val value = FixtureJson.decodeFromJsonElement(serializer, fixtureFields)
                val decoded = Decoded(key, fields, fixtureFields, value)
                val reason = reject(decoded)
                if (reason != null) {
                    markSkipped(key, reason)
                    null
                } else {
                    skipped.remove(key)
                    decoded
                }
            } catch (e: SerializationException) {
                markSkipped(key, e.message)
                null
            } catch (e: IllegalArgumentException) {
                markSkipped(key, e.message)
                null
            }
        }
    }

    private fun markSkipped(key: String, reason: String?) {
        if (skipped.add(key)) Log.w(TAG, "Skipping undecodable record $key: $reason")
    }

    private fun JsonElement?.asContent(): String? = (this as? JsonPrimitive)?.takeIf { it.isString }?.contentOrNull

    private suspend fun <T> storage(block: suspend () -> T): T = try {
        block()
    } catch (e: CancellationException) {
        // Room cancels its own scope when the database is closed; only our caller's cancellation propagates.
        currentCoroutineContext().ensureActive()
        throw RepositoryException.Storage(e.message ?: e.toString())
    } catch (e: RepositoryException) {
        throw e
    } catch (e: SQLiteException) {
        throw RepositoryException.Storage(e.message ?: e.toString())
    } catch (e: androidx.sqlite.SQLiteException) {
        throw RepositoryException.Storage(e.message ?: e.toString())
    } catch (e: IllegalStateException) {
        throw RepositoryException.Storage(e.message ?: e.toString())
    }

    private companion object {
        const val TAG = "LocalRepository"
        const val DATA_VERSION_KEY = "dataVersion"
        const val ACTIVE_PROJECT_KEY = "activeProject"
        const val PROFILE_NAME_KEY = "profile:name"
        const val APPEARANCE_KEY = "appearance"
        const val PROFILE_PHONE_KEY = "profile:phone"

        /** The sync engine's „project seen on the server“ flag (`SyncEngine.knownKey`). */
        const val KNOWN_PREFIX = "known:"

        /** OB-35b: the house questions of a project are answered or dismissed (device only). */
        const val HOUSE_DONE_PREFIX = "houseQuestions:"
        const val FIRST_STEPS_PREFIX = "firstSteps:"
        const val FIRST_STEPS_INVITED_PREFIX = "firstStepsInvited:"
        const val FIRST_STEPS_OPEN = "open"
        const val FIRST_STEPS_HIDDEN = "hidden"
        const val FIRST_STEPS_DONE = "done"
        const val DISCARDED_PREFIX = "discarded:"
        const val VIEWER_FACTS = 3
        val DOCUMENT_KINDS = setOf("offer", "contract", "invoice", "plan")
        const val STATUS_RESOLVED = "resolved"
        const val STATE_AWARDED = "awarded"
        const val STATE_DECLINED = "declined"
        const val STATE_OPEN = "open"
        const val FIRM_MAX = 128

        /** docs/rechnungen.md: the installment of a final invoice and the document states screens 71/72 set. */
        const val FINAL_PAYMENT_TITLE = "Schlusszahlung"
        const val INVOICE_OPEN = "offen"
        const val INVOICE_PAID = "bezahlt"
        val MAIL_KINDS = setOf("defect-reminder", "offer-reminder", "award")
        const val PREF_PREFIX = "pref:"
        const val ORIGIN_IMPORT = "import"
        const val ORIGIN_APP = "app"
        const val PDF_MIME = "application/pdf"
        const val MAX_IMPORT_BYTES = 52_428_800L
        const val COPY_BUFFER = 8192
        const val TITLE_MAX = 255
        val PDF_MAGIC = "%PDF-".toByteArray(Charsets.US_ASCII)
        val BERLIN: ZoneId = ZoneId.of("Europe/Berlin")
    }
}
