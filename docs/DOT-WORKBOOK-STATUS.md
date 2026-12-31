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

## Nächste Schritte
1. Autorisierte, regulär verfügbare Flutter-Umgebung zur Verifikation verwenden, ohne laufende private Projekte zu stören; neue und bestehende Widgettests ausführen und echte UI auf kleinen und großen Displays prüfen.
2. Layoutfehler beheben. Die Heftgestaltung anhand konkreter Aufgabentypen weiterentwickeln (Zehnerfelder, Zahlenstrahl, Schrift-/Schreiblinien, Silbenstruktur); relevante Darstellungen an bestehende Aufgabenlogik anbinden.
3. Bestehende adaptive Funktionalität prüfen: Fehlerhypothesen, gezielte Kontrollaufgaben, gestufte Hilfen, selbstständiger Transfer, Spacing. Neue Mechanismen mit synthetischen Fällen testen, nicht als validierte Lernwirkung ausgeben.

Fortlaufend echte Ergebnisse, offene Punkte und nächste Schritte dokumentieren. Keine automatische CI auslösen oder Veröffentlichung ohne entsprechende Freigabe.
