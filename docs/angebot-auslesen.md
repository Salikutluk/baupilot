# Angebot auslesen: Firma und Preis automatisch

Wunsch des Nutzers (17.12.2026): Wenn ein Angebot hochgeladen wird, sollen Firmenname und Preis aus dem PDF gelesen
werden, statt sie im Formular „Zuordnen“ abzufragen.

## Verhalten

- Nach dem Import (Dokumente „+“, Gewerk „Angebot hinzufügen“) wird das PDF auf dem Gerät gelesen, bevor „Zuordnen“
  aufgeht. Gefundene Werte stehen dann schon in „Firma“ und „Preis brutto“ (bei Rechnung/Vertrag: „Betrag brutto“).
- Unter den Feldern steht dann „Aus dem PDF übernommen. Bitte kurz prüfen.“ Die Felder bleiben änderbar.
- Was nicht gefunden wird, bleibt leer (nichts wird geraten). Schon gespeicherte Werte werden nie überschrieben.
- Der Vorschlag gilt nur direkt nach dem Import in dieser App-Sitzung.

## Technik

- iOS: PDFKit-Textebene; Seiten ohne Text (Scan) über Vision-Texterkennung (`DocumentTextExtractor`).
- Android: Seiten mit `PdfRenderer` rendern, Text mit ML Kit Text Recognition (Latin, gebündelt, offline);
  `DocumentTextExtractor`. Neue Abhängigkeit `com.google.mlkit:text-recognition`.
- iOS liest die Textebene aller Seiten als Druckzeilen (Zeilen nach Position, nicht in der Zeichenreihenfolge des PDFs) (bis 40, die letzten drei immer) und erkennt Seite 1 zusätzlich per Vision,
  weil Briefköpfe oft nur als Bild im PDF stehen. Android erkennt Seite 1 und die letzten drei Seiten per ML Kit.
  Erkannte Zeilen werden nach Position zu Druckzeilen zusammengesetzt.
- Regeln (`OfferTextReader`, gleich auf beiden Plattformen):
  - Preis: größter Betrag auf einer Brutto-Zeile („brutto“, „Gesamtbetrag“, „Endbetrag“, „Angebotssumme“, „zu zahlen“,
    „inkl. MwSt“ …), sonst auf einer Summen-Zeile (ohne „netto“ und Steuerzeilen), sonst der größte Betrag im PDF.
    Steht der Betrag in der Zeile nach dem Label, zählt er auch.
  - Firma: zuerst nur auf Seite 1 gesucht, dann im ganzen PDF. Erste Zeile mit Rechtsform (GmbH, AG, KG, OHG, UG, GbR, e. K.) außerhalb der Fußzeile
    (Amtsgericht, HRB, Bank, Steuer …) und nicht im Fließtext („… der Muster GmbH und unsere …“); AG/KG/UG vor einer Zahl ist
    ein Geschoss („Aufbau KG 150 mm“); bei „Inh. …“ die Zeile darüber; sonst der erste Teil der Absenderzeile
    „Firma · Straße · PLZ Ort“ (auch „|“, das die Texterkennung als „I“ oder „l“ liest; mindestens Firma und ein Teil mit PLZ, weil die Texterkennung einen Trenner auch als „1“ lesen kann). Ein Prozentsatz („19,00 %“) ist kein Betrag. Die Textebene wird nach Position zu Zeilen gesetzt (Bezeichnung und Betrag in zwei Spalten).
- Keine Daten verlassen das Gerät für diesen Schritt. Die KI-Auswertung im Backend (`offer-analysis`) bleibt unverändert.

## Entscheidungen (kleine, später änderbar)

- AA-1: Auslesen auf dem Gerät statt über die KI im Backend: sofort, offline, ohne Kosten. Die Backend-KI liest den
  Preis schon (`offers.analysis.total`); sie könnte später einen leeren Preis nachtragen.
- AA-2: „Zuordnen“ bleibt als Prüfschritt (Gewerk und Typ wählt weiter der Nutzer); kein Snapshot-Referenzbild betroffen,
  der Bogen steht nicht im Prototyp.
- AA-3 (18.12.2026, Test des Nutzers mit einer echten Auftragsbestätigung, 11 Seiten): Briefkopf nur im Seitenbild,
  Bruttosumme auf Seite 10. Vorher wurden nur Seite 1, 2 und die letzte gelesen und kein OCR bei vorhandener Textebene;
  Ergebnis war keine Firma und ein Positionspreis (5.984,16 €) statt 35.700 €. Behoben wie oben beschrieben.
- AA-4 (18.12.2026, drei weitere echte Angebote des Nutzers: lexoffice-PDF, Crystal-Reports-PDF über 12 Seiten,
  Scan aus Notizen): Firma endet nach der Rechtsform („… GmbH Sanitär-Heizung-Gas“ → „… GmbH“); eine Rechtsform braucht
  ein eigenes Wort davor („2 KG“ = Kellergeschoss ist keine Firma); Absenderzeile ohne erkannte Trenner wird an der
  Straße getrennt; Labels auch ohne Leerzeichen („G e s a m t b e t r a g“); Brutto-Label als Tabellenkopf nimmt den
  Betrag aus den nächsten drei Zeilen; Beträge vor „%“ zählen nicht. Tests mit erfundenen Namen in diesen Formen.
- AA-5 (18.12.2026, Konfigurator-Angebot über 13 Seiten): Beträge wie „€29 265,14“ (Leerzeichen als Tausender, nur
  direkt nach „€“) und eine „Gesamtsumme der zusätzlichen …“ (Rabatte) über der Zeile „Angebotspreis Brutto“. Ergebnis
  war 969,19 €. Jetzt gewinnen ausdrückliche Brutto-Labels („Brutto“, „Rechnungsbetrag“, „zu zahlen“, „Endbetrag“,
  „inkl. MwSt“) vor „Gesamtsumme“/„Gesamtbetrag“.
- AA-6 (18.12.2026, Wunsch des Nutzers: beim Auslesen soll man sehen, dass etwas passiert): „Zuordnen“ öffnet sofort
  nach dem Speichern des PDFs und zeigt während des Lesens einen Ladekreis (Primärfarbe) mit „PDF wird gelesen …“ und
  „Firma und Preis werden aus dem Dokument übernommen. Das dauert nur einen Moment.“ Danach erscheint das Formular mit
  den gefundenen Werten. „Abbrechen“ geht jederzeit (das PDF bleibt gespeichert), „Sichern“ wirkt erst nach dem Lesen.
  Kein Prototyp-Screen betroffen; der Zustand ist aus Design-System-Teilen gebaut (kleine Entscheidung, später änderbar).
