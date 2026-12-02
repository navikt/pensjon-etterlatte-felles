#import "ey.typ": *

#let inntektsseksjoner(data, spraak) = {
  let velg(en, nn, nb) = if spraak == "en" { en } else if spraak == "nn" { nn } else { nb }
  let svarverdi(objekt) = tekst(hent(objekt, "svar", "verdi"))
  let har-neste-aar = har(hent(data, "inntektNesteAar"))
  for (noekkel, overskrift) in (
    ("inntekt", if har-neste-aar {
      velg("Expected income this year", "Forventa inntekt i år", "Forventet inntekt i år")
    } else { velg("Income", "Inntekt", "Inntekt") }),
    ("inntektNesteAar", velg("Expected income next year", "Forventa inntekt neste år", "Forventet inntekt neste år")),
  ) {
    let inntekt = hent(data, noekkel)
    if noekkel == "inntekt" or har(inntekt) [
      #h2(overskrift)
      #raddata(hent(inntekt, "arbeidsinntekt"))
      #let naering = hent(inntekt, "naeringsinntekt")
      #raddata(hent(naering, "inntekt"))
      #if har(hent(naering, "inntekt")) and tekst(hent(naering, "inntekt", "svar", "innhold")) != "0" [
        #let jevn-inntekt = hent(naering, "erNaeringsinntektOpptjentJevnt")
        #raddata(hent(jevn-inntekt, "valg"))
        #if svarverdi(hent(jevn-inntekt, "valg")) == "NEI" [
          #raddata(hent(jevn-inntekt, "beskrivelse"))
        ]
      ]
      #raddata(hent(inntekt, "inntektFraUtland"))
      #let andre = hent(inntekt, "andreInntekter")
      #raddata(hent(andre, "valg"))
      #if svarverdi(hent(andre, "valg")) == "JA" [
        #for felt in ("inntekt", "beskrivelse") [#raddata(hent(andre, felt))]
      ]
      #let endring = hent(inntekt, "noeSomKanPaavirkeInntekten")
      #raddata(hent(endring, "valg"))
      #if svarverdi(hent(endring, "valg")) == "JA" [
        #raddata(hent(endring, "grunnTilPaavirkelseAvInntekt"))
        #if svarverdi(hent(endring, "grunnTilPaavirkelseAvInntekt")) == "ANNEN_GRUNN" [
          #raddata(hent(endring, "beskrivelse"))
        ]
      ]
    ]
  }
}
