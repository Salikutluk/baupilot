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
- Gelesen werden Seite 1, 2 und die letzte Seite. Erkannte Zeilen werden nach Position zu Druckzeilen zusammengesetzt.
- Regeln (`OfferTextReader`, gleich auf beiden Plattformen):
  - Preis: größter Betrag auf einer Brutto-Zeile („brutto“, „Gesamtbetrag“, „Endbetrag“, „Angebotssumme“, „zu zahlen“,
    „inkl. MwSt“ …), sonst auf einer Summen-Zeile (ohne „netto“ und Steuerzeilen), sonst der größte Betrag im PDF.
    Steht der Betrag in der Zeile nach dem Label, zählt er auch.
  - Firma: erste Zeile mit Rechtsform (GmbH, AG, KG, OHG, UG, GbR, e. K.) außerhalb der Fußzeile
    (Amtsgericht, HRB, Bank, Steuer …); bei „Inh. …“ die Zeile darüber; sonst der erste Teil der Absenderzeile
    „Firma · Straße · PLZ Ort“.
- Keine Daten verlassen das Gerät für diesen Schritt. Die KI-Auswertung im Backend (`offer-analysis`) bleibt unverändert.

## Entscheidungen (kleine, später änderbar)

- AA-1: Auslesen auf dem Gerät statt über die KI im Backend: sofort, offline, ohne Kosten. Die Backend-KI liest den
  Preis schon (`offers.analysis.total`); sie könnte später einen leeren Preis nachtragen.
- AA-2: „Zuordnen“ bleibt als Prüfschritt (Gewerk und Typ wählt weiter der Nutzer); kein Snapshot-Referenzbild betroffen,
  der Bogen steht nicht im Prototyp.
