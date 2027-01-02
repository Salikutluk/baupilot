# Firmen ansehen · Firma aus dem Angebot anlegen

Wunsch des Nutzers (02.01.2027): „Das Anlegen einer Firma ist nicht wirklich gut. Ich kann eine Firma, die ich angelegt
habe, nirgends sehen. Außerdem möchte ich eine Firma mit den Angaben aus den Angeboten anlegen, dort steht alles.“

Stand: Entwurf von Claude, wartet auf die Freigabe des Nutzers (ändert freigegebene Screens 4 und 49 und das Backend).
Baut auf docs/angebot-auslesen.md (PDF lesen auf dem Gerät) auf. Branch `claude/firmen`. Bilder: docs/firmen/.

## Heute

- „Firma hinzufügen“ (Screen 49, aus dem Gewerk-Menü) legt eine Zeile in `firms` an. Kein Screen zeigt sie danach.
- Angebote tragen den Firmennamen als Text (`offers.firm`) und nur dann `firmId`, wenn es schon eine Firma mit genau
  diesem Namen gibt. Beim Import liest die App nur Firma und Preis aus dem PDF.

## Neu

| Nr. | Screen | Route | Inhalt |
|---|---|---|---|
| 77 | Firmen | `firms` | Alle Firmen des Bauvorhabens, gruppiert nach Gewerk (Reihenfolge der Phasen). Zeile: Initialen, Name, Unterzeile (Ansprechpartner, sonst Telefon, sonst E-Mail, sonst „Angefragt am …“), Plakette „Beauftragt“ (grün) oder der Angebotspreis. Firmen, die nur als Name in einem Angebot stehen (ohne `firms`-Zeile), erscheinen auch, mit Unterzeile „Kontakt fehlt“. Firma mit Angeboten in mehreren Gewerken steht in jedem. Ohne Gewerk: Abschnitt „Ohne Gewerk“. Kopf „5 Firmen · 1 beauftragt“. Knopf „Firma hinzufügen“ (öffnet 49 mit Gewerk-Auswahl). Leer: „Noch keine Firmen. Firmen entstehen aus Ihren Angeboten oder über „Firma hinzufügen“.“ |
| 78 | Firma | `firm/{id}` | Name, Unterzeile „{Gewerk} · Beauftragt“ bzw. „{Gewerk} · Angebot 9.800 €“. Knöpfe „Anrufen“ (tel:) und „E-Mail“ (mailto:), nur mit Nummer bzw. Adresse. Zeilen nur für gefüllte Felder: Ansprechpartner, Telefon, E-Mail, Adresse. Abschnitt „Angebote“ mit den Angeboten dieser Firma (öffnet das Dokument). Hinweis „Aus dem Angebot vom 10.12. übernommen.“, wenn die Firma beim Import entstand. „Bearbeiten“ öffnet 49 als „Firma bearbeiten“ (gleiche Felder, zusätzlich Zeile „Firma löschen“). Bei „Kontakt fehlt“: Karte „Kontakt aus dem Angebot lesen“ (liest das PDF erneut, öffnet 49 vorbefüllt). |
| 79 | Zuordnen · Angebot | `document/{id}/details` | Der bestehende Bogen nach dem Import (bisher ohne Prototyp), bei Typ „Angebot“ zusätzlich die Karte „Als Firma speichern“ (Schalter, an) mit dem Gelesenen: Ansprechpartner, Telefon, E-Mail, Adresse (nur Gefundenes). Unterzeile „Neu unter Firmen · aus dem PDF gelesen“. Gibt es die Firma schon (Name ohne Groß/Klein): Titel „Bekannte Firma“, Unterzeile „Leere Felder werden ergänzt“; nie wird etwas überschrieben. „Angaben ändern“ öffnet 49 vorbefüllt. Sichern legt Angebot und Firma an und setzt `offers.firmId`. |

Geändert:

- Screen 4 Profil: Abschnitt Bauvorhaben bekommt die Zeile „Firmen“ mit „5 Firmen“ (iOS) bzw. „5 Firmen · 1 beauftragt“ (Android), öffnet 77.
- Screen 49 Firma hinzufügen: neues Feld „Adresse“ unter Telefon. Aus 78 heißt der Titel „Firma bearbeiten“.

## Auslesen (OfferTextReader, beide Plattformen)

Zusätzlich zu Firma und Preis, auf Seite 1 zuerst, dann im ganzen PDF; nichts wird geraten:

- E-Mail: erste Adresse `name@domain.tld`, die nicht zum Empfänger gehört (der Bauherr steht meist im Adressfeld: seine
  Adresse aus dem Profil wird übersprungen). Bevorzugt Adressen, deren Domain zum Firmennamen passt.
- Telefon: Zeile mit „Tel“, „Telefon“, „Fon“, „Mobil“ (nicht „Fax“), die Nummer dahinter.
- Ansprechpartner: nach „Ansprechpartner“, „Ihr Ansprechpartner“, „Bearbeiter“, „Sachbearbeiter“, „Inhaber“, „Inh.“.
- Adresse: Straße mit Hausnummer und „PLZ Ort“ aus dem Briefkopf bzw. der Absenderzeile der Firma (nicht das Adressfeld
  des Empfängers).

## Daten (Backend)

- `firms`: neue Spalten `address` (varchar 256, optional) und `documentId` (varchar 64, optional: aus welchem Angebot die
  Firma entstand). Rechte wie bisher. Merge deployt die Spalten.
- Keine Änderung an `offers` (`firmId` gibt es schon).

## Entscheidungen (Vorschlag)

| # | Entscheidung |
|---|---|
| FI-1 | Einstieg über Profil → Bauvorhaben → „Firmen“ (neben „Beteiligte“). Beteiligte = Personen mit Zugang zur App, Firmen = Kontakte ohne Zugang. |
| FI-2 | Beim Import eines Angebots wird die Firma standardmäßig mit angelegt (Schalter an); Bekanntes wird nur ergänzt, nie überschrieben. |
| FI-3 | Alte Angebote ohne Firmenzeile erscheinen in der Liste als „Kontakt fehlt“ statt einer Massen-Nachtragung beim Update. |
| FI-4 | Firma löschen entfernt nur den Kontakt; Angebote behalten den Namen. |
| FI-5 | WhatsApp und Nachrichten-Vorlagen: eigenes Konzept (separater Thread), hier nur Anrufen und E-Mail. |
