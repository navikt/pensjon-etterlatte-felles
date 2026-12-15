import com.github.navikt.tbd_libs.rapids_and_rivers.JsonMessage
import com.github.navikt.tbd_libs.rapids_and_rivers.test_support.TestRapid
import io.mockk.mockk
import no.nav.etterlatte.Notifikasjon
import no.nav.etterlatte.SendNotifikasjon
import no.nav.etterlatte.Soeknad
import no.nav.etterlatte.mapper
import no.nav.tms.varsel.action.EksternKanal
import no.nav.tms.varsel.action.OpprettVarsel
import no.nav.tms.varsel.builder.VarselActionBuilder
import org.apache.kafka.clients.producer.MockProducer
import org.apache.kafka.common.Cluster
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.BeforeEach
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.TestInstance
import tools.jackson.module.kotlin.readValue

@TestInstance(TestInstance.Lifecycle.PER_CLASS)
internal class NotifikasjonTest {
    private val mockKafkaProducer =
        MockProducer<String, String>(
            Cluster.empty(),
            true,
            mockk(relaxed = true),
            mockk(relaxed = true),
            mockk(relaxed = true)
        )

    private val sendMelding =
        SendNotifikasjon(
            mapOf(
                "BRUKERNOTIFIKASJON_BESKJED_TOPIC" to "test_topic",
                "BRUKERNOTIFIKASJON_KAFKA_GROUP_ID" to "bah",
                "NAIS_NAMESPACE" to "etterlatte",
                "NAIS_APP_NAME" to "etterlatte-notifikasjoner",
                "NAIS_CLUSTER_NAME" to "dev-gcp"
            ),
            mockKafkaProducer
        )

    @BeforeEach
    fun before() {
        mockKafkaProducer.clear()
    }

    @Test
    fun `Skal opprette notifikasjon til innsender ved innsending av forlenget omstillingsstoenad`() {
        val innsender =
            mapper.readTree(
                this::class.java.getResource("omstillingsstoenad.json")!!.readText()
            )["innsender"]
        val foedselsnummer = innsender["foedselsnummer"]["svar"].asString()
        val rapid = TestRapid()
        Notifikasjon(sendMelding, rapid)

        rapid.sendTestMessage(
            JsonMessage
                .newMessage(
                    mapOf(
                        "@event_name" to "soeknad_innsendt",
                        "@dokarkivRetur" to mapOf("journalpostId" to "5"),
                        "@fnr_soeker" to foedselsnummer,
                        "@skjema_info" to
                            mapOf(
                                "type" to "FORLENGET_OMSTILLINGSSTOENAD",
                                "innsender" to innsender
                            ),
                        "@lagret_soeknad_id" to 4
                    )
                ).toJson()
        )

        val melding = mockKafkaProducer.history().single()
        val varsel = mapper.readValue<OpprettVarsel>(melding.value())
        val forventetTekst = "Vi har mottatt søknaden din om forlengelse av omstillingsstønad"
        assertEquals(forventetTekst, varsel.tekster.single().tekst)
        assertEquals(foedselsnummer, varsel.ident)
        assertEquals(varsel.varselId, melding.key())
        assertEquals(listOf(EksternKanal.SMS), varsel.eksternVarsling?.prefererteKanaler)
        assertEquals(forventetTekst, varsel.eksternVarsling?.smsVarslingstekst)

        val kvittering = rapid.inspektør.message(0)
        assertEquals("notifikasjon_sendt", kvittering["@event_name"].asString())
        assertEquals("5", kvittering["@journalpostId"].asString())
        assertEquals("4", kvittering["@lagret_soeknad_id"].asString())
        assertEquals(
            "SendNotifikasjon 5",
            rapid.inspektør.key(0)
        )
    }

    @Test
    fun `Skal opprette notifikasjon til innsender ved innsending av barnepensjon`() {
        val json = this::class.java.getResource("barnepensjon.json")!!.readText()
        val soeknad: Soeknad = mapper.readValue(json)

        val inspector =
            TestRapid()
                .apply {
                    Notifikasjon(
                        sendMelding,
                        this
                    )
                }.apply {
                    sendTestMessage(
                        JsonMessage
                            .newMessage(
                                mapOf(
                                    "@event_name" to "soeknad_innsendt",
                                    "@dokarkivRetur" to "123456",
                                    "@fnr_soeker" to "26430489347",
                                    "@skjema_info" to mapper.readTree(json),
                                    "@lagret_soeknad_id" to 4,
                                    "@dokarkivRetur" to (mapOf("journalpostId" to "5"))
                                )
                            ).toJson()
                    )
                }.inspektør

        assertEquals("notifikasjon_sendt", inspector.message(0).get("@event_name").asString())
        assertEquals("Notifikasjon sendt", inspector.message(0).get("@notifikasjon").asString())
        assertEquals("5", inspector.message(0).get("@journalpostId").asString())
        assertEquals("4", inspector.message(0).get("@lagret_soeknad_id").asString())
        assertEquals("SendNotifikasjon 5", inspector.key(0))
        assertEquals(mockKafkaProducer.history().size, 1)

        val varsel = mapper.readValue<VarselActionBuilder.OpprettVarselInstance>(mockKafkaProducer.history()[0].value())
        assertEquals("Vi har mottatt søknaden din om barnepensjon", varsel.tekster[0].tekst)
        assertEquals(
            soeknad.innsender.foedselsnummer.value,
            varsel.ident
        )
    }

    @Test
    fun `Skal opprette notifikasjon til innsender ved innsending av omstillingsstoenad`() {
        val json = this::class.java.getResource("omstillingsstoenad.json")!!.readText()
        val soeknad: Soeknad = mapper.readValue(json)

        val inspector =
            TestRapid()
                .apply {
                    Notifikasjon(
                        sendMelding,
                        this
                    )
                }.apply {
                    sendTestMessage(
                        JsonMessage
                            .newMessage(
                                mapOf(
                                    "@event_name" to "soeknad_innsendt",
                                    "@dokarkivRetur" to "123456",
                                    "@fnr_soeker" to "26430489347",
                                    "@skjema_info" to mapper.readTree(json),
                                    "@lagret_soeknad_id" to 4,
                                    "@dokarkivRetur" to (mapOf("journalpostId" to "5"))
                                )
                            ).toJson()
                    )
                }.inspektør

        assertEquals("notifikasjon_sendt", inspector.message(0).get("@event_name").asString())
        assertEquals("Notifikasjon sendt", inspector.message(0).get("@notifikasjon").asString())
        assertEquals("5", inspector.message(0).get("@journalpostId").asString())
        assertEquals("4", inspector.message(0).get("@lagret_soeknad_id").asString())
        assertEquals("SendNotifikasjon 5", inspector.key(0))
        assertEquals(mockKafkaProducer.history().size, 1)

        val varsel = mapper.readValue<VarselActionBuilder.OpprettVarselInstance>(mockKafkaProducer.history()[0].value())
        assertEquals(
            "Vi har mottatt søknaden din om omstillingsstønad",
            varsel.tekster[0].tekst
        )
        assertEquals(
            soeknad.innsender.foedselsnummer.value,
            varsel.ident
        )
    }
}