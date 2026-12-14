#import "/lib/ey.typ": dokument, header, container
#import "/lib/utvidet-oms-inntekt.typ": inntektsseksjoner

#let grunnlag = json("/data/eypdfgen/forlenget_omstillingsstoenad_v1.json")

// Henter tekstnodene fra innholdet uten å ta med stilverdier.
#let tekster(verdi) = {
  if type(verdi) == content {
    if verdi.func() == text { (verdi.text,) }
    else { tekster(verdi.fields()) }
  } else if type(verdi) == array {
    verdi.map(tekster).flatten()
  } else if type(verdi) == dictionary {
    verdi.values().map(tekster).flatten()
  } else { () }
}

#for (spraak, innevaerende, neste) in (
  ("nb", "Forventet inntekt i år", "Forventet inntekt neste år"),
  ("nn", "Forventa inntekt i år", "Forventa inntekt neste år"),
  ("en", "Expected income this year", "Expected income next year"),
) {
  let resultat = tekster(inntektsseksjoner(grunnlag, spraak))
  let skille = resultat.position(verdi => verdi == neste)
  assert(skille != none, message: "Mangler neste års overskrift på " + spraak)
  let foer = resultat.slice(0, skille)
  let etter = resultat.slice(skille + 1)
  assert(innevaerende in foer)
  for verdi in ("240000", "30000", "Utleie av hybel") {
    assert(verdi in foer)
    assert(verdi not in etter)
  }
  for verdi in ("345000", "12000", "6000", "4000", "Utleie neste år", "Ny jobb neste år") {
    assert(verdi in etter)
    assert(verdi not in foer)
  }
}

#for (spraak, overskrift, neste) in (
  ("nb", "Inntekt", "Forventet inntekt neste år"),
  ("nn", "Inntekt", "Forventa inntekt neste år"),
  ("en", "Income", "Expected income next year"),
) {
  for med-null in (false, true) {
    let data = grunnlag
    if med-null { data.inntektNesteAar = none }
    else { data.remove("inntektNesteAar") }
    let resultat = tekster(inntektsseksjoner(data, spraak))
    assert(overskrift in resultat)
    assert("240000" in resultat)
    assert(neste not in resultat)
    assert("345000" not in resultat)
  }
}

#for noekkel in ("inntekt", "inntektNesteAar") {
  for valg in ("NEI", "VET_IKKE") {
    let data = grunnlag
    data.at(noekkel).andreInntekter.valg.svar = (verdi: valg, innhold: valg)
    data.at(noekkel).andreInntekter.beskrivelse.svar.innhold = "SKJULT_UTLEIE"
    data.at(noekkel).andreInntekter.inntekt.svar.innhold = "987654"
    data.at(noekkel).noeSomKanPaavirkeInntekten.valg.svar = (verdi: valg, innhold: valg)
    data.at(noekkel).noeSomKanPaavirkeInntekten.beskrivelse.svar.innhold = "SKJULT_ENDRING"
    data.at(noekkel).noeSomKanPaavirkeInntekten.grunnTilPaavirkelseAvInntekt.svar.innhold = "SKJULT_GRUNN"
    let resultat = tekster(inntektsseksjoner(data, "nb"))
    for verdi in ("SKJULT_UTLEIE", "987654", "SKJULT_ENDRING", "SKJULT_GRUNN") {
      assert(verdi not in resultat)
    }
    assert("240000" in resultat)
    assert("345000" in resultat)
  }

  let data = grunnlag
  data.at(noekkel).noeSomKanPaavirkeInntekten.grunnTilPaavirkelseAvInntekt.svar = (
    verdi: "BYTTE_AV_JOBB", innhold: "Bytte av jobb",
  )
  data.at(noekkel).noeSomKanPaavirkeInntekten.beskrivelse.svar.innhold = "SKJULT_BESKRIVELSE"
  let resultat = tekster(inntektsseksjoner(data, "nb"))
  assert("Bytte av jobb" in resultat)
  assert("SKJULT_BESKRIVELSE" not in resultat)
}

#let lang = grunnlag
#let start = "Start på lang beskrivelse.\n"
#let slutt = "\nSlutt på beskrivelse."
#let beskrivelse = start + ("Inntekt fra utleie. " * 60).slice(0, 1000 - start.len() - slutt.len()) + slutt
#assert.eq(beskrivelse.len(), 1000)
#{
  lang.inntektNesteAar.arbeidsinntekt.svar.innhold = "0"
  lang.inntektNesteAar.naeringsinntekt.inntekt.svar.innhold = "0"
  lang.inntektNesteAar.inntektFraUtland.svar.innhold = "0"
  lang.inntektNesteAar.andreInntekter.inntekt.svar.innhold = "0"
  lang.inntektNesteAar.andreInntekter.beskrivelse.svar.innhold = beskrivelse
}
#let resultat = tekster(inntektsseksjoner(lang, "nb"))
#let neste-aar = resultat.slice(resultat.position(verdi => verdi == "Forventet inntekt neste år") + 1)
#assert.eq(neste-aar.filter(verdi => verdi == "0").len(), 4)
#assert(beskrivelse in neste-aar)

#show: dokument.with(tittel: "Tester for inntekt i utvidet OMS")
#header("Tester for inntekt i utvidet OMS")
#container[#inntektsseksjoner(grunnlag, "nb")]
#pagebreak()
#container[#inntektsseksjoner(lang, "nb")]
