# Rechenblitz & Wortblitz – Entwicklungsstatus

Stand: 31.12.2026 (Europe/Berlin)

## Auftrag
Eigenständige, schulbuch- und übungsheftähnliche Aufgabenflächen für Klassen 1–4, ohne geschützte Buchseiten zu kopieren. Bestehende adaptive Lernlogik, Aufgabeninhalt und Bewertung erhalten.

## Ausgangspunkt
- `feat/learning-core-v1`: `cf7860b1fc6568241cd330d63b330195c6d0ac19`
- Mathematik-Heftansicht: `fb7ca9b0880f26fc083ad65c2403a2b1e35abe2a` (7 Dateien).
- Wortblitz-Heftansicht: `d859c9dcdba96d260210a99b03f47146cbab9104` (2 Dateien).
- Beide Änderungen stammen vom selben Basiscommit; keine überschneidenden Dateipfade. Die integrierte Testversion übernimmt sie unverändert.

## Prüfstatus
- Dart-Format/Syntax und Git-Diff-Prüfung in beiden Ausgangsbranches erfolgreich.
- Neue Widgettests zu Heft-Layout, kleinen Displays, hoher Schriftgröße, Kontrast, Tabletbreite, Vorlesen, langen Lesetexten und Schreiblinien vorhanden.
- Flutter-Widgettests und tatsächliche UI/Build noch nicht ausgeführt: SDK-Initialisierung auf dem Cloud-Rechner blockiert. Keine Wiederholung oder Umgehung derselben Sicherheitsentscheidung.
- Keine Freigabe, kein Merge auf Main oder feat/learning-core-v1.

## V2 – konkrete Heftaufgaben
- Mathematik: Zahlenfreunde-Training nutzt strukturierte Zehner-/Zwanzigerfelder mit Fünferreihen, vorgegebenen gefüllten und selbst gelegten ringförmigen Punkten. Falsche Überfüllung bleibt möglich; keine automatische Korrektheitsanzeige. Antwortprüfung unverändert, Aufgabenwechsel setzt Eingabe zurück. Commit `35eae3e0d87fed32b9f6708e16be585a53a87623`.
- Wortblitz: Silbenbögen erscheinen ausschließlich unter vom Kind gewählten Bausteinen bei den vorhandenen Silbenbau-Aufgaben; auch falsche Bausteine neutral, Undo aktualisiert die Darstellung. Keine Zielanzahl/Ansicht der korrekten Trennung vorab. Commit `15407708f21d26edf102f7e9346501c862638856`.
- Beide V2-Branches basieren auf `e98e791d2111cfda032e1a9a27ea49ad25ae481f` (gemeinsame V1); keine überschneidenden Dateipfade. Beide enthalten zusätzliche Widgettests. Git-Diff-Prüfungen bestanden; mathematische Mengenregeln zusätzlich in einem Python-Spiegel für 3.310 Kombinationen geprüft (kein Flutter-Test). Dart/Flutter in neuem Cloud-Checkout nicht verfügbar. Keine erneute SDK-Initialisierung nach Sperre, keine kompilierten Tests oder UI-Sichtung.
- Didaktischer Rahmen: [PIKAS – Darstellungsmittel](https://pikas.dzlm.de/unterricht/zahlen-und-operationen/darstellungsmittel) und [KMK Deutsch Primarbereich](https://www.kmk.org/fileadmin/Dateien/veroeffentlichungen_beschluesse/2022/2022_06_23-Bista-Primarbereich-Deutsch.pdf); eigene Darstellungen, keine vorweggenommene Lösung.

## V2 – Flutter-Qualifikation 31.12.2026
- Geprüfter V2-Ausgangscommit: `26135156db7b32116096493febd0e1ee0b187c59`. Separater Testcheckout auf dem Mac mit vorhandener Flutter 3.50.1 stable / Dart 3.14.0, kein SDK-Upgrade, kein GitHub-CI-Lauf.
- **44 gezielte Widgettests bestanden** (Heftaufgaben, Zahlenfreunde, Wortblitz, kleine Displays/Barrierefreiheit).
- Erster vollständiger Lauf: 1.550 bestanden, 2 fehlgeschlagen (positionsabhängige Widgettests bei Scrollen langer Texte und Umschalten einer Sachaufgabe). Beide Tests korrigiert: echte sichtbare, antippbare Ziele nach Scrollen und Settling verifiziert; Deutschantwort jetzt tatsächlich abgegeben und Rundenerfolg geprüft; Rechenaufgabe schaltet beide Eingabemodi hin und zurück. Keine Lernlogik oder produktiven Widgets geändert.
- **Wiederholung gesamte Testsuite: 1.552/1.552 bestanden**, Exit 0. Die zwei korrigierten Testdateien wurden unverändert aus dem geprüften Checkout übernommen.
- Aktuelle Mac-SDK-Version erforderte lokal drei Änderungen der aufgelösten Abhängigkeiten (listen, test_api, vector_math) und generierte Analysekonfiguration; diese lokalen Anpassungen wurden nicht ins Repo übernommen. Original-Lockfile bleibt unverändert. Kein Claim über einen mit dem ursprünglichen Lockfile identischen Build. Physische Geräte-/Screenshotprüfung bleibt offen.

## Nächste Schritte
1. Physische Geräte-/Screenshotprüfung und Build der integrierten Fassung durchführen, sobald eine passende autorisierte Umgebung verfügbar ist; vor weiteren größeren UI-Änderungen Screenshots und ggf. Layoutkorrekturen prüfen. Keine Wiederholung der unveränderten erfolgreichen Gesamtsuite ohne neuen Entwicklungsanlass.
2. Layoutfehler beheben und weitere Heft-Aufgabentypen gezielt entwickeln (Zahlenstrahl/Stellenwerttafel; Wortstämme oder Verlängern/Ableiten, Schreiblinien für relevante Aufgaben). Relevante Darstellungen an bestehende Aufgabenlogik anbinden; bereits umgesetzte Zehnerfelder/Silbenbögen nicht duplizieren.
3. Bestehende adaptive Funktionalität prüfen: Fehlerhypothesen, gezielte Kontrollaufgaben, gestufte Hilfen, selbstständiger Transfer, Spacing. Neue Mechanismen mit synthetischen Fällen testen, nicht als validierte Lernwirkung ausgeben.

Fortlaufend echte Ergebnisse, offene Punkte und nächste Schritte dokumentieren. Keine automatische CI auslösen oder Veröffentlichung ohne entsprechende Freigabe.
