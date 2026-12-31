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

## V2 – visuelle Prüfung und Legende korrigiert
- Auf dem Mac mit vorhandener Flutter-Installation zwei vollständige reale Aufgabenansichten im Widgettest bei 412×915 logischen Pixeln erzeugt: Zahlenfreunde mit zwei gesetzten Punkten; Wortblitz mit zwei gewählten Sprechsilben. Roboto und MaterialIcons für die Vorschau geladen; keine physischen Android-Geräte-Screenshots.
- Sichtprüfung deckte Schriftabhängigkeit der Unicode-Punktsymbole in der Legende auf. Durch gefülltes/umrandetes Material-Icon entsprechend den tatsächlichen Punkten ersetzt; mit flexiblen Texten auch 320px/200 % Schrift skalierbar. Test für beide grafischen Symbole und ihre Beschriftungen ergänzt. Keine Bewertungs-/Lernlogik geändert.
- **207/207 gezielte Tests** erfolgreich (Touch-Interaktion, Zahlenfreunde, Layout/Barrierefreiheit, zwei Screenshot-Tests). Vorherige vollständige Qualifikation 1.552/1.552 bleibt für den vorangegangenen Commit gültig.
- Reproduzierbares manuelles Vorschauwerkzeug: `tool/dot_workbook_preview_test.dart`. Mit installiertem Flutter-SDK, aus dem Repo: `FLUTTER_ROOT=/pfad/zum/flutter flutter test --no-pub --concurrency=1 --update-goldens tool/dot_workbook_preview_test.dart`. Die zwei PNGs entstehen lokal unter `tool/goldens/`, nicht als automatische CI. Ausführbarer Test des Werkzeugs: 2/2 bestanden.
- Sichtgeprüfte PNGs als Standalone-Bilder an Michael ausgeliefert; SHA256: Mathematik `c27d7533871e41430f0ef7cea1be3427824500f9cbbce0862d5687d4a6c7b827`, Deutsch `df408d12e063ffc31e88f8abdc8c45c29eb31da306829b13007cc53a3cdbf268`.

## V3 – weitere konkrete Übungen
- Mathematik: gemeinsame Stellenwerttafel mit einer durchgängigen Zeile, M/HT/ZT/T/H/Z/E, Null-Platzhaltern, deutlicher Tausendergrenze, beschrifteten/semantischen Auswahlmöglichkeiten. In statischer Darstellung, interaktiver Zerlegung und Stellenwahl angebunden. Normale Breite alle sieben Stellen sichtbar; bei extrem schmaler Breite/großer Schrift horizontal scrollbar statt Umbruch. Nur Eingabezustand, keine Soll-Lösung. Branch-Commit `f9a68b9f052c56f1bdb8c6642e9d8eb4af758b6f`; Python-Spiegel für 0..1.000.000 und 105 Layoutkombinationen; vier Widgettests vorbereitet.
- Deutsch: 13 vorhandene Auslautverhärtung-Aufgaben Klasse 3/4 mit expliziten geschlossenen Wortstämmen/Lücken (z. B. Hände → Han_ mit d/t), Antwort erst nach eigener Auswahl, vorhandene Ganzwortbewertung und Entwurfszustand erhalten, fehlerspezifische Verlängerungshinweise ohne Verschenken der Lösung. Branch-Commit `d8d89dcd1ab0bd4694daa798311fdb1b3bf7c8ea`; 13/13 statisch auf eindeutige Lösung geprüft, drei Widgettests vorbereitet.
- Beide Zweige basieren auf `618a4cc96bcf3bcad50b148be8301174c500717c`, Dateipfade disjunkt; vorliegende V3 kombiniert sie. Zunächst auf separatem Kandidatenbranch geprüft (Commit d517316b4d5830c14a622d08dc8f286ea563e315), keine Veröffentlichung.
- Gezielter Flutter-Testlauf: 236 bestanden, ein Test beim Scrollen auf 320px/200 % Schrift fehlgeschlagen. Widgettest so verbessert, dass die sichtbare antippbare Auswahl, gespeicherte Eingabe, sichtbare Prüftaste und richtige Abgabe tatsächlich überprüft werden. Nachprüfung erfolgreich.
- Gesamtsuite auf bestehender Mac-Flutter-Installation 3.50.1: **1.559/1.559 Tests bestanden**. Lokale SDK-bedingte Abhängigkeitsauflösung wie zuvor, Original-Lockfile unverändert. Kein Claim über einen lockfile-identischen Build.
- Reproduzierbares Vorschauwerkzeug um zwei vollständige Screens erweitert (Stellenwertwahl und Auslaut-Lücke), 4/4 manuelle Widget-Screenshot-Tests bestanden. Sichtprüfung: beide Ansichten vollständig und ohne abgeschnittene Texte bei 412×915; keine Lösung vorgewählt. SHA256: Stellenwerttafel 54e365fbb2b82789aae6bd1ebb799beacf26e3d1f1894c46426ffed30095c951, Auslaut-Lücke acfa518ca86aaddec7219bf4e4b000e5accf689a91933f7a425ab8465f78991b. Physische Geräteprüfung ausstehend.

## V4 – Zahlenstrahl und Wortfamilien (31.12.2026)
- Rechenblitz: maßstäblicher Zahlenstrahl statt generischer Slider-Linie. Gleichmäßige Taktstriche, adaptive beschriftete Ticks, neutrale Markierung der eigenen Position; Nachbarzahlen, Lücke, Zahlenfolge und große Nachbarzahlen nutzen dieselbe Darstellung. Native Slider-/Rundungs-/Abgabelogik unverändert; Widget erhält keine Soll-Antwort. 1.696 Skalierungskombinationen im Python-Spiegel geprüft. Commit `dea3765ac4aafc1890a3620684aa0e001504dd74`.
- Wortblitz: 12 bestehende Wortfamilien-Markieraufgaben Klasse 3/4 mit rechteckigen Wortkärtchen, deutlicher eigener Auswahl (Häkchen und Kontur zusätzlich zur Farbe), flexiblem Umbruch. Richtige und falsche gewählte Wörter bleiben bis zur Prüfung identisch; Bewertung, Auswahlfolge, Entwurf und Abwahl erhalten. Commit `ab732051aad829431314dace7beda82b8576ebad`.
- Kandidat `5861160cedad1a2f79ad09205951ac13c34ae7c6`: 11/12 gezielte Tests, ein tatsächlicher Beschriftungsüberlappungsfehler bei 320px/200 % Schrift. Fehler beseitigt: endgültige Schrift korrekt vermessen, lange Endpunktbeschriftungen bei Platzmangel in getrennten Höhenzeilen statt Verkleinerung/Überlappung, Labels innerhalb des Viewports. Test verlangt sichtbare, nicht überlappende Rechtecke. Fix `7726a07a9dde3531c4848ee9331197e723e98376`.
- Geprüfter kombinierter Kandidat `405544e7280db2cd895a1a0f7cb5d9d25556060e`: **12/12 gezielte Tests, 1.564/1.564 Gesamttests, 6/6 manuelle Widgetvorschauen bestanden**. Original-Lockfile und Analysekonfiguration nicht verändert eingecheckt; lokales SDK 3.50.1 löste erneut drei Pakete abweichend auf. Vorschauen 412×915 visuell geprüft, keine vorab verratene Lösung. SHA256 Zahlenstrahl f4768ba179a5bc8b7b4564aa3846e68f1c817e268326572eeddf46f1cd1990bf, Wortfamilien 54ec47780034ae31cc7b357138a87d16f2327cf1dec5185a6b7a1a6db3f59595.

## Android-Buildprüfung V3 und V4
- Vorhandenes Mac-Flutter 3.50.1, Android SDK 36; die in V3 eingecheckte Gradle 9.3.1/AGP 9.1.0/Kotlin 2.4.0 Kombination schlug bereits beim Kompilieren des Flutter-Gradle-Plugins fehl. In separaten Testcheckouts ausschließlich lokal an die Template-Versionen des vorhandenen SDK angepasst: Gradle 9.5.0, AGP 9.3.1, Kotlin 2.4.20. Keine systemweite Änderung oder SDK-Installation; keine Modifikationen an den ursprünglichen Builddateien, Analysekonfiguration oder Lockfile in Git übernommen.
- V3: beide Debug-APKs erfolgreich gebaut und ZIP-Integrität geprüft. V4: beide Debug-APKs (ca. 165 MiB je App) aus dem geprüften Kandidaten erfolgreich gebaut, ZIP-Integrität und Paket-IDs mit aapt geprüft. Rechenblitz `de.mdkks.rechenblitz`, SHA256 417665fb6efd3888f7a99b5acc0ff592feda3fa70332e300908356d9597b0636; Wortblitz `de.mdkks.wortblitz`, SHA256 329ec7c1d9edc6d75f460d680227890af7e01a5afa85b2b6450a46e618a3f68c. Beide minSDK24/targetSDK36; keine Release-Signierung.
- APKs liegen auf Michaels Mac im isolierten Checkout `/Volumes/1TB Mac Mini/Dot-Checks/Rechenblitz-v4-20261231/build/app/outputs/flutter-apk/`. Keine Android-Geräte verbunden, daher keine Installation oder physische Laufzeitprüfung; ein verbundenes iOS-Gerät nicht genutzt (Repo enthält kein iOS-Projekt). Bei künftiger Geräteprüfung nicht vorhandene Produktiv-App deinstallieren oder Daten überschreiben.

## Nächste Schritte
1. Physische Android-Geräteprüfung, sobald ein geeignetes autorisiertes Testgerät verfügbar ist; Debug-APK gebaut, keine unveränderten Tests wiederholen. Keine Veröffentlichung.
2. Weitere authentische Heftaufgaben gezielt entwickeln, z. B. Zahlenmauer mit fehlendem Stein, Wortstamm/Verlängern/Ableiten oder geeignete Leseaufgaben. Gezielte Darstellungen an bestehende Aufgabenlogik anbinden; keine bereits umgesetzten Übungen duplizieren.
3. Bestehende adaptive Funktionalität auditieren: Fehlerhypothesen, gezielte Kontrollaufgaben, gestufte Hilfen, selbstständiger Transfer, Spacing. Neue Mechanismen mit synthetischen Fällen testen, nicht als validierte Lernwirkung ausgeben.

Fortlaufend echte Ergebnisse, offene Punkte und nächste Schritte dokumentieren. Keine automatische CI auslösen oder Veröffentlichung ohne entsprechende Freigabe.
