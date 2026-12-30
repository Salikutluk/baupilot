# UX-Review 4 · Fertighaus, weitere Gewerke, Hinweis im Protokoll (30.12.2026)

## Entscheidungen des Nutzers (30.12.2026, Projekt-Chat, Berlin)

| Zeit | Frage | Entscheidung |
|---|---|---|
| 22:04 | Rechtlicher Satz im Abnahmeprotokoll (offener Punkt 1 aus UX-Review 3) | „The Abnahme protokol is nothing legally binding. That protocol is just a protocol nothing more.“ → **kein rechtlicher Satz** |
| 22:04 / 22:06 | Standard-Gewerkeliste mit Fertighaus (offener Punkt 3) | Der Nutzer kennt die Liste nicht; wir entwerfen sie. „I agree with you. Proceed like this“ → **Entwurf von uns, als vorläufig gekennzeichnet** (UX4-A, UX4-B) |
| 22:06 | Grenzwerte für Messwerte (offener Punkt 4) | Empfehlung angenommen: **keine Grenzwerte**, Messwerte werden weiter nur festgehalten, ohne Bewertung |
| 22:07 | Name „Abnahmeprotokoll“ für ein Protokoll, das nur festhält | Karte: „Keep the name, add a note“ → **Name bleibt**, das PDF bekommt einen Hinweis (UX4-C) |
| 22:39 | Widersprechende Sätze im Protokoll umformulieren? | Karte: „Yes, reword them to match“ → **umformuliert** (UX4-D) |

Offen bleibt die Frage, ob das unterschriebene Dokument „Prüfprotokoll“ heißen soll; bis zur Antwort wird **nichts umbenannt**.

Dieses Dokument ist die Spezifikation für beide Plattformen. Quelle der Wahrheit sind die geänderten Prototypen unter `design/prototype/`; alle Standard-Renderings bleiben byte-gleich (geprüft), die neuen Zustände liegen unter `docs/ux-review-4/zustaende/<Name>_<Zustand>_<ios|android>_<light|dark>.png`. Seite-an-Seite-Bilder der Goldens unter `docs/ux-review-4/golden-<ios|android>/`.

Für alles gilt: beide Plattformen, „Sie“-Form, **keine Schemaänderung**, kein Backend-Code. Jeder Screen höchstens 1,5 % (bzw. seine eingetragene Grenze); ein Bild darüber wird zurückgehalten und gemeldet, keine Grenze wird angehoben.

## VORLÄUFIG: fachlicher Inhalt ohne Prüfung

Die Zuordnung der Gewerke zu den Ausbaustufen (UX4-A) und die vier neuen Zeilen (UX4-B) sind ein **Entwurf ohne fachliche Prüfung**, genau wie die Prüfinhalte („Prüfinhalte nach gängiger Praxis entworfen“). Grundlage: übliche Angebotsstufen von Fertighausanbietern (Ausbauhaus, technikfertig, belagsfertig, schlüsselfertig; Lieferung ab Oberkante Bodenplatte bzw. Keller; Bodenplatte/Keller, Hausanschlüsse und Außenanlagen meist getrennt). In Code und Fixtures steht an den Stellen ein Kommentar „VORLÄUFIG (docs/ux-review-4.md)“. Eine Fachperson sollte die Tabelle vor dem Start prüfen (offener Punkt 7 der UX-Review 3).

## UX4-A · Fertighaus: „Wie weit baut Ihr Hausanbieter aus?“

**Wann:** nur wenn die Bauweise „Fertighaus“ ist (`projects.construction`, gewählt in „Bauvorhaben anlegen“). Massiv und Holz verhalten sich wie heute. Demo-Projekt (Massiv) und Beispielmodus bleiben unverändert.

**Frage (Screen 65, Zustand `HausFragen_Ausbaustufe`):** als **erste** Frage, sie zählt in „Frage n von N“ mit (N = 9, nach „Ja, mit Keller“ 8). „Später“ steht auf ihr, „Zurück“ ab der nächsten. Im Prototyp ist sie der 9. Eintrag von `Q` (damit die Schrittnummern der anderen Fragen bleiben) und wird mit `fertig = true` als erste gezählt.

- Titel: „Wie weit baut Ihr Hausanbieter aus?“
- Untertitel: „Was Ihr Hausanbieter liefert, ordnen wir ihm zu. Bodenplatte oder Keller und Außenanlagen vergeben Sie selbst.“
- Antworten (Titel / Wirkung):
  1. Ausbauhaus / Hülle mit Dach und Fenstern
  2. Technikfertig / Dazu Heizung, Elektro und Sanitär
  3. Belagsfertig / Dazu Estrich und Innenputz, die Böden machen Sie
  4. Schlüsselfertig / Alles ab Bodenplatte, ohne Außenanlagen
  5. Weiß ich noch nicht / Vorerst nur die Hülle über den Hausanbieter
- Unbeantwortet oder „Überspringen“ = wie „Weiß ich noch nicht“.

**Welche Gewerke „über Hausanbieter“ laufen** (Standardgewerke nach Bedeutung, neue Gewerke aus Frage 5 nur, wenn sie im Plan sind):

| Stufe | Gewerke über den Hausanbieter |
|---|---|
| Hülle (Ausbauhaus, Weiß ich noch nicht) | Rohbau, Zimmerer, Dachdecker, Fenster & Türen, Außenputz/Fassade |
| Technikfertig | Hülle + Elektro, Sanitär & Heizung |
| Belagsfertig | Technikfertig + Estrich, Innenputz, Trockenbau |
| Schlüsselfertig | Belagsfertig + Fliesen, Maler, Bodenleger, Innentüren, Treppe |

Nie über den Hausanbieter: Erdarbeiten, Bodenplatte/Keller, Außenanlagen, Photovoltaik, Küche, Garage/Carport. Sie vergibt der Bauherr wie bisher.

**Wirkung auf den Plan (Screen 66, Zustand `ZeitplanVorschau_Fertighaus`):**
- **Bodenplatte bzw. Keller** wird ein eigenes Gewerk vor dem Haus, am bisherigen Beginn des Rohbaus: „Bodenplatte“ (1 Monat) bei „Nein, auf Bodenplatte“, „Keller“ (2 Monate) bei „Ja, mit Keller“, „Bodenplatte/Keller“ (1 Monat) bei „Noch offen“ oder ohne Antwort. Es ist ein neues Gewerk ohne eigene Prüfliste (allgemeine Prüfungen und eigene Prüfpunkte), wie die Gewerke aus Frage 5.
- **Hausmontage:** Rohbau, Zimmerer, Dachdecker und Fenster & Türen (soweit im Plan) bekommen dasselbe Zeitfenster von 1 Monat direkt nach Bodenplatte/Keller. Alle folgenden Gewerke rücken um die gesparten Monate nach vorn (Ende des bisherigen letzten Hüllen-Gewerks minus Ende der Hausmontage). Neue Gewerke ordnen sich danach ein wie heute (HF-A7).
- Die Gewerke über den Hausanbieter bleiben im Plan, mit allen Prüfungen. In der Vorschau steht unter dem Namen „Hausmontage · über Hausanbieter“ (die vier Hüllen-Gewerke) bzw. „über Hausanbieter“ (die übrigen); Darstellung wie der bestehende Hinweis unter dem Namen (iOS `hint`, Android neu dieselbe Zeile 13 `muted`).
- Beispiel im Prototyp: Technikfertig, sonst die Antworten von `HouseAnswers.SAMPLE`, Baubeginn März 2027 → Bodenplatte Mär 2027, Hausmontage Apr 2027, Elektro Mai – Jun 2027 … Außenanlagen Okt – Dez 2027, „Letztes Gewerk endet voraussichtlich Dezember 2027“. Android: „13 Gewerke · davon 2 optional“ (die Zahl zählt jetzt die Zeilen).

**Hausanbieter (Daten ohne Schemaänderung):** beim Übernehmen des Plans („Zeitplan übernehmen“)
- ein Eintrag in `firms`: `name` „Hausanbieter“, `tradeId` = das erste Gewerk über den Hausanbieter (Rohbau), sonst leer;
- je Gewerk über den Hausanbieter ein `offers`-Eintrag: `tradeId`, `firm` „Hausanbieter“, `firmId` = der Firmen-Eintrag, `state` „awarded“, `awardedAt` jetzt, `price` leer, `meta` „über Hausanbieter“. Damit gilt das Gewerk als **beauftragt**: kein „Angebote einholen“, keine Aufforderung, Angebote anzufordern; „Beauftragte Firmen“ zeigt „Hausanbieter“.
- Es geht **keine** Auftragsmitteilung und keine E-Mail hinaus (die Firma hat keine Adresse; es gibt kein Angebot).
- Ein Gewerk, das schon Angebote, eine Vergabe, Zahlungen, Prüfungen oder Dokumente hat, bleibt wie es ist (OB-35d); nur Gewerke ohne Vergabe werden zugeordnet. Ein späteres erneutes Übernehmen legt keinen zweiten „Hausanbieter“ an.
- Kosten: ein beauftragtes Angebot ohne Preis zählt nicht in die Prognose und zeigt keinen Betrag; Endpreis und Abschläge gehen wie bei jedem beauftragten Gewerk.
- Die Ausbaustufe selbst wird nicht gespeichert; das Ergebnis sind die Vergaben (wie die übrigen Antworten, haus-fragen.md „Daten“).

**Hausanbieter bearbeiten:**
- Gewerk-Menü (Screen 47, Zustand `GewerkMenue_Hausanbieter`): in einem Gewerk über den Hausanbieter heißt die Zeile „Firma hinzufügen“ stattdessen „Hausanbieter bearbeiten“ (gleiches Symbol).
- Sie öffnet „Firma hinzufügen“ (Screen 49) im Zustand `FirmaHinzufuegen_Hausanbieter`: Titel „Hausanbieter“, Felder vorbelegt (Firma „Hausanbieter“, die übrigen wie gespeichert), keine Gewerk-Auswahl, Hinweis „Gilt für alle Gewerke über den Hausanbieter. Tragen Sie den Namen Ihres Anbieters ein, er erscheint dann in diesen Gewerken.“
- „Sichern“ ändert den `firms`-Eintrag und den `firm`-Namen aller Angebote mit dessen `firmId`.

Nicht ohne neues Feld möglich (weggelassen): ein Gesamtpreis für den Hausanbieter-Vertrag über mehrere Gewerke, und die gespeicherte Ausbaustufe (zum späteren Ändern ohne die Fragen).

## UX4-B · „Was gehört noch dazu?“: vier Zeilen mehr

Frage 5 bekommt nach „Treppe“ vier Zeilen, Standard **Nein**, mit Ja / Vielleicht / Nein wie die anderen (Zustand `HausFragen_Frage5`):

| Zeile | Unterzeile | Einordnung im Plan (je 1 Monat, schiebt nichts) |
|---|---|---|
| Innenputz | Wände und Decken innen | nach Sanitär & Heizung |
| Außenputz/Fassade | Putz oder Verkleidung | nach Fenster & Türen |
| Innentüren | Türen und Zargen | nach Maler, hinter Bodenleger und Küche |
| Garage/Carport | Stellplatz am Haus | nach Außenanlagen |

Die Gewerke haben keine eigene Prüfliste: allgemeine Prüfungen und eigene Prüfpunkte. Es werden keine Prüfinhalte erfunden. Die Standardliste der 11 Gewerke bleibt unverändert. Gespeicherte Antworten im alten Format (5 Zeilen) gelten mit „Nein“ für die neuen Zeilen.

## UX4-C · Hinweis im Protokoll-PDF

Wortlaut (vom Nutzer am 30.12.2026 freigegeben; **eine Anwältin oder ein Anwalt sollte ihn vor dem Start lesen**):

> Dieses Protokoll dokumentiert die gemeinsame Prüfung. Es ist keine Abnahmeerklärung.

- Im Protokoll-PDF beider Plattformen eine Zeile (11 pt) direkt vor den Unterschriften.
- Der Satz steht je Plattform in **einem** String (Android `strings.xml`, iOS `Localizable`), und die PDF-Tests prüfen ihn.
- Nicht auf Screens, außer ein Screen zeigt den Protokolltext selbst (heute keiner).
- Nur neu erzeugte PDFs; ein schon unterschriebenes und gespeichertes Protokoll wird nicht verändert.

**Wortlaut, der dem Hinweis widerspricht (nur gemeldet, nicht geändert):**
- Screen 14 „Abnahme & Unterschrift“ (Ios/AndAbnSignatur) und im PDF unter „Vorbehalt“ (`reservation` aus der Unterschrift): „Die Abnahme erfolgt unter Vorbehalt der aufgeführten Mängel und Fristen.“ Der Satz sagt, dass eine Abnahme erfolgt.
- Screen 69 „Protokoll prüfen“, Hauptknopf: „Verbindlich abschließen“.
- Screen 14 Titel „Abnahme abschließen“ und Knopf „Protokoll abschließen“ (passt zum Namen, sagt aber „Abnahme“).

## UX4-D · Protokoll-Wortlaut (vom Nutzer freigegeben am 30.12.2026)

Karte „Reword the protocol sentences that contradict the new note?“, Antwort des Nutzers am 30.12.2026, 22:39 (Berlin): „Yes, reword them to match“. Zuerst auf Empfehlung gebaut, **als eigener Commit, der sich allein zurücknehmen lässt**. Nur Text, über die String-Ressourcen; der Dokumentname „Abnahmeprotokoll“ und alle anderen Verwendungen von „Abnahme“ bleiben.

| Ort | alt | neu |
|---|---|---|
| Screen 14 (Hinweis) und PDF-Abschnitt „Vorbehalt“ | Die Abnahme erfolgt unter Vorbehalt der aufgeführten Mängel und Fristen. | Die aufgeführten Mängel und Fristen wurden gemeinsam festgehalten. |
| Screen 14 Titel (iOS Überschrift, Android Kopfzeile) und iOS-Zurück in Screen 69 | Abnahme abschließen | Protokoll abschließen |
| Screen 69 Hauptknopf | Verbindlich abschließen | Protokoll abschließen |

Neue Referenzen: `AbnSignatur` und `ProtokollPruefen`, iOS und Android, hell und dunkel. Ein schon unterschriebenes Protokoll behält seinen gespeicherten Vorbehaltstext. Unverändert und nur gemeldet: Android-Überschrift „Vorbehaltene Mängel“ (Screen 14) und der PDF-Abschnittstitel „Vorbehalt“.

## Bilder

| Zustand | Datei | Prototyp-Schalter |
|---|---|---|
| HausFragen_Ausbaustufe | docs/ux-review-4/zustaende | `fertig = true`, `step = 9` |
| HausFragen_Frage5 | docs/ux-review-4/zustaende | `step = 5` |
| ZeitplanVorschau_Fertighaus | docs/ux-review-4/zustaende | `fertig = true` |
| GewerkMenue_Hausanbieter | docs/ux-review-4/zustaende | `haus = true` |
| FirmaHinzufuegen_Hausanbieter | docs/ux-review-4/zustaende | `haus = true` |

Keine Referenz unter `design/reference/` ändert sich (alle Standard-Renderings byte-gleich). `scripts/icons.json`: Quellzeilen von AndGewerkMenue (:42) und Ios/AndFirmaHinzufuegen (:51) nachgezogen; `scripts/design-v1.sha256` neu.

## Offene Punkte

- Fachliche Prüfung der Tabelle in UX4-A und der Zeilen in UX4-B.
- Kellerabdichtung bleibt als Prüfpunkt im Rohbau, auch beim Fertighaus mit Keller (der Keller ist dort ein eigenes Gewerk ohne Prüfliste).
- Gesamtpreis des Hausanbieters und gespeicherte Ausbaustufe brauchen ein neues Feld.
- Umbenennung in „Prüfprotokoll“: Frage an den Nutzer offen.
