# Vollständiger Wortblitz-Heftlayout-Audit V12

Stand: 31.12.2026, Ausgangsbasis `62f6c89c947d4e3abd1a895fab1fda3acc808693`. Erfasst wird der **gesamte endliche Katalog**, nicht nur die vorangegangenen neuen Übungsbeispiele. Keine Fremd-Schulbuchseiten, keine realen Kinderdaten. Fachlich akzeptierte Antworten und IDs bleiben erhalten. Bei einer mehrdeutigen Verbform (`g2-inflect-run-she-build`, „Sie … schnell“) wurde das Subjekt als „Das Mädchen“ präzisiert; die bisherige beabsichtigte Antwort `rennt` bleibt unverändert.

## 1. Umfang und Beleggrenzen

- Quellinventar: 832 Aufgaben aus 32 Katalogdateien, 188/194/214/236 Aufgaben pro Klasse 1/2/3/4. Die sechs tatsächlichen `GermanTaskInteraction`-Pfade sind vollständig erfasst.
- Automatisierter semantischer Audit: `test/german_workbook_catalog_audit_test.dart` prüft jede der 832 IDs auf Eindeutigkeit, vorhandene fachliche Modellvalidierung, unveränderte Auswahlmenge und tatsächliche spezialisierte Projektionsbedingungen. Er deckt die gemischten Runden und Lernchecks auf **Daten-/Routingebene** ab, da diese denselben Screen und die gespeicherten Tasks verwenden. Er behauptet keine individuelle visuelle Abnahme jedes Zustands.
- Opt-in Layout-Sweep: `tool/dot_german_catalog_layout_audit_test.dart` besucht pro ausgewählter ID den echten `GermanTrainingScreen` mit originalem `LearningAppTheme`, Roboto und MaterialIcons aus dem installierten Flutter-SDK und scrollt durch dessen komplette **initiale** Aufgaben-/Eingabeansicht. Er prüft geometrische Textglyphen aller gebauten Textabsätze, Framework-Ausnahmen, Scrollbarkeit und gibt betroffene IDs aus. Keine Screenshots aller Aufgaben, keine vollständige Prüfung aller möglichen Antwortkombinationen oder tatsächlichen Endgeräte. TextField-Caret, TTS-Audio, Auswertung aller Antwortpfade und reale Screenreader-Ausgabe sind nicht durch diesen geometrischen Test abgedeckt.
- Die neue gezielte Widgettestdatei `test/german_verb_gap_test.dart` übt echte Fehler, Fortsetzung, Korrektur, unabhängige Folgeübung, neutrale Lerncheck-Darstellung, 320px/200%-Glyphen und langes generisches Markieren. Die bestehenden V1–V11 fachlichen und Widgettests bleiben erhalten; ein V6-Narrow-Test prüft jetzt die neue tatsächliche Mehrzeilen-Native-Markierung.
- **Tatsächliche Flutter-Verifikation auf Michaels vorhandenem autorisierten Mac:** Erster vollständiger Durchlauf mit Standard-Testfont Ahem meldete die AppBar-Beschriftung. Die tatsächliche App-Theme-/Roboto-Prüfung in beiden Größen fand ausschließlich die 48 Schreibaufgaben mit der betreffenden Eingabebeschriftung „Deine Antwort“. Diese wurde aus dem beschränkten InputDecorator heraus in eine tatsächlich umbrechende sichtbare Beschriftung mit semantisch beschriftetem TextField verlegt; Eingabewert und Bewertung blieben erhalten.
- **Finaler realer Katalog-Layout-Sweep mit Roboto/MaterialIcons und LearningAppTheme:** 832/832 Aufgaben bei 320px/200% (2.741 Frames, 28.876 Textabsatzprüfungen, 0 Fehler-IDs); 832/832 Aufgaben bei 412px/100% (832 Frames, 10.119 Textabsatzprüfungen, 0 Fehler-IDs). Insgesamt 1.664 geprüfte Aufgaben-/Größenkombinationen. Geometrischer Widget-Sweep, keine 1.664 manuell geprüften Screenshots und keine physische Geräteprüfung. Die fokussierten Tests für reale Eingaben und Hilfezustände sind separate Evidenz; die endgültige Vollsuite wird in STATUS dokumentiert.

Aufruf (Batches beliebig, keine CI/Veröffentlichung):
```sh
flutter test test/german_workbook_catalog_audit_test.dart test/german_verb_gap_test.dart
FLUTTER_ROOT=/pfad/zum/flutter-sdk flutter test tool/dot_german_catalog_layout_audit_test.dart --timeout 30m \
  --dart-define=DOT_GERMAN_WIDTH=320 --dart-define=DOT_GERMAN_TEXT_PERCENT=200 \
  --dart-define=DOT_GERMAN_OFFSET=0 --dart-define=DOT_GERMAN_LIMIT=208
```
Für 412px/100% die Breite und den Prozentwert ändern; Offsets 0, 208, 416, 624 decken alle 832 IDs ab. `DOT_GERMAN_AUDIT`-Ausgaben nennen tatsächlich geprüfte Tasks, Frames, Absätze und Fehler-IDs. Keine unbeobachtete Endgeräteprüfung behaupten.

## 2. Layoutpfade und Maßnahmen

| Pfad | Aufgaben | Darstellung / aktueller Stand |
|---|---:|---|
| singleChoice: Sprachregeln/Orthografie (V26) | 26 | Originale Regel- oder Prüfwortfragen, eigene zuletzt gewählte Antwort, Satzendzeichen auf eigener Schreiblinie, gestufte Fehlerhilfe. |
| singleChoice: Worterkennung/Wortfamilien/Komposita (V27) | 44 | Originalbild und große Wortkarten, bzw. eigene Wortfamilien-/Komposita-Auswahl mit sichtbarer letzter Wahl. |
| singleChoice: Grammatik-/Zeitformwahl (V28) | 24 | 14 direkt wählbare Originalsatzspannen, zwei bewusst getrennte Prädikatswahlen, sechs eigene Verb-Lücken und zwei Zeitformwahlen. |
| singleChoice: Wortarten und Wortformen (V29) | 30 | Artikel-/Verb-Lücken, Einzahl→eigene Mehrzahl, direkte Adjektiv-/Verbwahl im Originalsatz. |
| singleChoice: Schrift-/ABC-/Silben-/Wortbausteinwahl (V30) | 30 | Kleine→große Buchstaben, neutrale Buchstaben-/ABC-Wahl, Sprechprobe nur zur eigenen Fehlwahl und eigene Wortbaustein-Zielform. |
| singleChoice: Leseverständnis/Lesestrategien (V31) | 34 | Originaler vollständiger Lesetext mit eigener Wahl und spezifischer Beleg-/Schlussfolgerungs-/Ablaufhilfe; zwei kodierte Schrittlisten. |
| singleChoice: Wörterbuch/Satzverbindung/Textüberarbeitung (V32) | 20 | Acht Wörterbuchfragen (alphabetisch, Grundform, Leitwortbereich), sechs eigene Verbindungswort-Lücken, sechs Ausgangstexte mit vollständigen Fassungswahlen und gezielter Fehlerhilfe. |
| listeningChoice: Hörwahlheft (V24) | 58 | Originalaudio vor Wahl per gemeinsamem Callback-Gate; native Buchstaben- oder mehrzeilige Wahlfelder, keine sichtbare Audioantwort. |
| wordOrder: Alphabet/Wörterbuch (V14) | 36 | 12 ABC- und 24 Wörterbuchlisten; nur tatsächlich geordnete eigene Wörter auf nummerierten Schreiblinien, restliche Originalwörter als Auswahl, keine leeren Zielplätze. |
| wordOrder: Satzbau (V15) | 24 | Eigener Satz auf Schreiblinie, vollständiger Punkt erst bei allen Bausteinen, gemischte Originalteile, eindeutiger Arbeitsauftrag und geprüfte Satzvarianten. |
| wordOrder: schriftliche Handlungsreihenfolge (V16) | 24 | Eigene nummerierte Arbeitsschritte, unverändertes Thema, freie Originalauswahl und fachlich geprüfte alternative Abläufe. |
| wordOrder: Hörnacherzählung/Vortrag (V18) | 36 | 24 gehörte Geschichten + 12 Präsentationsreihenfolgen, eigene nummerierte Zusammenfassungen nach erfolgreichem Audio-Callback, kein sichtbarer Hörtext. |
| typedText: Schreibheft (V25) | 48 | Originale Satzbausteine, Ausgangssätze oder Ausgangstext; eigenes wachsendes mehrzeiliges Schreibfeld ohne vorgegebene Lösung. |
| wordBuilder: Auslaut-Lücke | 13 | V3 explizit verfasster Wortanfang, offener letzter Buchstabe. |
| wordBuilder: zusammengesetztes Nomen | 24 | V9 gewählte Teile und zusammengesetztes Wort auf Schreiblinie. |
| wordBuilder: wörtliche Rede | 12 | V10 eindeutige Originalzeichenfelder, alte nichtkanonische Entwürfe behalten generischen Builder. |
| wordBuilder: Sprechsilben | 12 | V2 eigene Silbenbögen, keine Soll-Silbengrenzen vorweg. |
| wordBuilder: Ableiten/Verlängern | 11 | V11 Ausgangswort und offene Zielform; V17 vier weitere eindeutige Prüfwort-Aufgaben. |
| wordBuilder: Verbform/Zeitform | 36 | **V12** echte Lücken direkt im vollständigen Satz, ursprüngliche Grundform/Heute-Satz erhalten. 12 Präsens, 4 regelmäßiges und 8 starkes Präteritum, 4 regelmäßiges und 8 starkes Perfekt. |
| wordBuilder: Ein-/Mehrzahl (V13) | 12 | Authentisches Einzahl-/Mehrzahl-Heftfeld mit ursprünglichem Einzahlwort, eigener Mehrzahl auf offener Schreiblinie und unveränderten Bausteinen; gestufte Hinweise bei unvollständiger, vertauschter oder falscher Auswahl. |
| wordBuilder: Grundwort und Wortfamilie (V17) | 14 | 12 Wortbildung und 2 Wortfamilien; eigene neutrale Bausteine und ganzes Wort auf Schreiblinie, keine vorgegebenen Lückenanzahl. |
| tokenSelection: direkter kurzer Lesesatz | 12 | V6 Originalreihenfolge/Punkt, bei zu langem skaliertem Label jetzt Mehrzeilen-Button statt abschneidendem Chip. |
| tokenSelection: direkter Lesetext | 41 | V7 volle Satzkarten mit Mehrzeilenumbruch. |
| tokenSelection: Satzglieder | 23 | V8 eigene Unterstreichung des Originalsatzes. |
| tokenSelection: Wortfamilien | 36 | V4 ruhiges Wortfeld, bei zu langen Beschriftungen jetzt Mehrzeilen-Button. |
| tokenSelection: Wortarten (V19) | 36 | Nomen mit Artikel, Adjektive und Verben direkt im vollständigen Originalsatz markieren; eigene Unterstreichung, differenzierte Wortartenproben. |
| tokenSelection: Selbstlautbuchstaben (V20) | 12 | Buchstaben des Originalworts in Originalreihenfolge direkt markieren; Groß-/Kleinschreibung und Doppellaut-Buchstaben erhalten. |
| tokenSelection: Satzart/Satzzeichen-Paar (V21) | 24 | Originalsatz mit ausschließlich eigenem Satzzeichen auf Schreiblinie, getrennte Satzart-Felder. |
| tokenSelection: Hörmarkierungen (V22) | 48 | Vier neutrale mehrzeilige Markieroptionen auf Heftfläche nach Audio-Callback; kein sichtbarer Hörtext. |
| tokenSelection: Originaltext-Spannen (V23) | 29 | Eindeutige Wortgruppen im vollständigen Originaltext direkt markieren; unveränderte feste Textteile sichtbar. |
| tokenSelection: getrennte Text-/Grammatikoptionen (V23) | 3 | Originalquelle und eigene Optionen getrennt, falls eine Option nicht wörtlich vorkommt bzw. nicht zusammenhängend ist. |
| tokenSelection: sicherer generischer Fallback | 0 | Originalfrage und vollständige Markieroptionen; bei zu langen Labeln jetzt wirklich umbruchfähige native Buttons, gleiche Auswahlwerte und Keys. Keine verfrühte Korrektheitsmarkierung. |
| **Summe** | **832** | Alle vorhandenen Aufgaben durch expliziten Pfad erfasst. |

Entscheidung für den generischen Fallback basiert auf der tatsächlichen verfügbaren Breite und skalierten Textmessung, nicht auf Sollantwort oder fixer Zeichenanzahl. Kurze Chips bleiben bei ausreichendem Platz erhalten, lange Markierphrasen nutzen native ausgewählte/screenreader-tappbare Mehrzeilenbuttons. Das verändert **nicht** die Bewertung, Präsentationsmischung, Auswahlmenge oder Entwurfsschlüssel. Auch Inline-Sätze behalten Satzzeichen als sichtbare Darstellung, nicht als Antworttoken. Bei V12-Verbformen gilt die gleiche Wortbausteinprüfung wie zuvor; lediglich die eigene Form erscheint direkt in der Lücke. Unvollständige, falsch geordnete und andere Bausteine erhalten beobachtungsabhängige gestufte Hinweise, fachlich aus der Verbformfamilie. Die bisherige Fehlerkategorie `wordBuilding` und adaptive Spacing-/Erstversuchslogik bleiben erhalten; ein optionaler aktueller Subtyp bleibt rückwärtskompatibel im Entwurf.

## 3. Katalogdateien und Klassen (vollständiges Quelleninventar)

| Datei | K1 | K2 | K3 | K4 | Summe |
|---|---:|---:|---:|---:|---:|
| german_extra_task_catalog.dart | 10 | 10 | 0 | 0 | 20 |
| german_grade_four_diversity_task_catalog.dart | 0 | 0 | 0 | 32 | 32 |
| german_grade_four_listening_diversity_task_catalog.dart | 0 | 0 | 0 | 16 | 16 |
| german_grade_four_extension_task_catalog.dart | 0 | 0 | 0 | 20 | 20 |
| german_grade_one_diversity_task_catalog.dart | 32 | 0 | 0 | 0 | 32 |
| german_grade_three_diversity_task_catalog.dart | 0 | 0 | 72 | 0 | 72 |
| german_grade_three_extension_task_catalog.dart | 0 | 0 | 6 | 0 | 6 |
| german_grade_two_diversity_task_catalog.dart | 0 | 40 | 0 | 0 | 40 |
| german_grammar_touch_task_catalog.dart | 4 | 12 | 4 | 0 | 20 |
| german_listening_touch_task_catalog.dart | 8 | 4 | 8 | 8 | 28 |
| german_lower_primary_depth_task_catalog.dart | 14 | 21 | 0 | 0 | 35 |
| german_lower_primary_task_catalog.dart | 30 | 33 | 0 | 0 | 63 |
| german_more_task_catalog.dart | 9 | 10 | 0 | 0 | 19 |
| german_morphology_touch_task_catalog.dart | 8 | 8 | 4 | 4 | 24 |
| german_ordering_touch_task_catalog.dart | 8 | 0 | 8 | 8 | 24 |
| german_phonics_listening_task_catalog.dart | 20 | 0 | 0 | 0 | 20 |
| german_punctuation_touch_task_catalog.dart | 0 | 13 | 0 | 12 | 25 |
| german_reading_diversity_task_catalog.dart | 6 | 6 | 0 | 6 | 18 |
| german_reading_evidence_task_catalog.dart | 6 | 6 | 4 | 8 | 24 |
| german_sentence_constituent_touch_task_catalog.dart | 0 | 0 | 10 | 10 | 20 |
| german_sentence_structure_expansion_task_catalog.dart | 0 | 0 | 18 | 12 | 30 |
| german_speaking_task_catalog.dart | 3 | 3 | 3 | 3 | 12 |
| german_starter_task_catalog.dart | 8 | 10 | 0 | 0 | 18 |
| german_thin_pool_expansion_task_catalog.dart | 0 | 12 | 0 | 10 | 22 |
| german_touch_task_catalog.dart | 4 | 6 | 8 | 4 | 22 |
| german_two_round_completion_task_catalog.dart | 0 | 0 | 8 | 14 | 22 |
| german_upper_primary_expansion_task_catalog.dart | 0 | 0 | 27 | 18 | 45 |
| german_vocabulary_touch_task_catalog.dart | 0 | 0 | 6 | 12 | 18 |
| german_word_recognition_task_catalog.dart | 18 | 0 | 0 | 0 | 18 |
| german_upper_primary_task_catalog.dart | 0 | 0 | 24 | 15 | 39 |
| german_writing_production_task_catalog.dart | 0 | 0 | 4 | 6 | 10 |
| german_writing_revision_expansion_task_catalog.dart | 0 | 0 | 0 | 18 | 18 |
| **Summe** | **188** | **194** | **214** | **236** | **832** |

## 4. Kompetenzen und Interaktionen (vollständige Quellenzählung)

| Kompetenz-ID | Einzelwahl | Hören/Wahl | Ordnen | Schreiben | Bauen | Markieren | Summe |
|---|---:|---:|---:|---:|---:|---:|---:|
| adjectiveRecognition | 6 | 0 | 0 | 0 | 0 | 12 | 18 |
| alphabeticalOrder | 6 | 0 | 12 | 0 | 0 | 0 | 18 |
| compoundWords | 10 | 0 | 0 | 0 | 24 | 0 | 34 |
| conversationRules | 0 | 6 | 0 | 0 | 0 | 12 | 18 |
| dictionarySkills | 8 | 0 | 24 | 0 | 0 | 0 | 32 |
| directSpeechPunctuation | 6 | 0 | 0 | 0 | 12 | 0 | 18 |
| discussionReasoning | 0 | 6 | 0 | 0 | 0 | 12 | 18 |
| letterSoundMatch | 6 | 20 | 0 | 0 | 0 | 0 | 26 |
| listeningComprehension | 0 | 6 | 0 | 0 | 0 | 12 | 18 |
| listeningMainIdeas | 0 | 6 | 0 | 0 | 0 | 12 | 18 |
| nounArticle | 6 | 0 | 0 | 0 | 0 | 12 | 18 |
| oralRetelling | 0 | 8 | 24 | 0 | 0 | 0 | 32 |
| presentationStructure | 0 | 6 | 12 | 0 | 0 | 0 | 18 |
| readingInference | 8 | 0 | 0 | 0 | 0 | 24 | 32 |
| sentenceComprehension | 6 | 0 | 0 | 0 | 0 | 12 | 18 |
| sentenceConnections | 6 | 0 | 0 | 12 | 0 | 0 | 18 |
| sentenceConstituents | 8 | 0 | 0 | 0 | 0 | 24 | 32 |
| sentencePunctuation | 6 | 0 | 0 | 0 | 0 | 12 | 18 |
| sentenceTypes | 6 | 0 | 0 | 0 | 0 | 12 | 18 |
| sentenceWordOrder | 0 | 0 | 24 | 0 | 0 | 0 | 24 |
| sentenceWriting | 0 | 0 | 0 | 24 | 0 | 0 | 24 |
| singularPlural | 6 | 0 | 0 | 0 | 12 | 0 | 18 |
| spellingStrategies | 8 | 0 | 0 | 0 | 24 | 0 | 32 |
| subjectPredicate | 8 | 0 | 0 | 0 | 0 | 24 | 32 |
| syllableSegmentation | 6 | 0 | 0 | 0 | 12 | 0 | 18 |
| textInformation | 6 | 0 | 0 | 0 | 0 | 12 | 18 |
| textMainIdea | 6 | 0 | 0 | 0 | 0 | 12 | 18 |
| textRevision | 6 | 0 | 0 | 12 | 0 | 0 | 18 |
| textSequence | 8 | 0 | 24 | 0 | 0 | 0 | 32 |
| verbInflection | 6 | 0 | 0 | 0 | 12 | 0 | 18 |
| verbRecognition | 6 | 0 | 0 | 0 | 0 | 12 | 18 |
| verbTenses | 8 | 0 | 0 | 0 | 24 | 0 | 32 |
| vowelConsonantRecognition | 6 | 0 | 0 | 0 | 0 | 12 | 18 |
| wordBuilding | 6 | 0 | 0 | 0 | 12 | 0 | 18 |
| wordFamilies | 10 | 0 | 0 | 0 | 2 | 36 | 48 |
| wordRecognition | 24 | 0 | 0 | 0 | 0 | 0 | 24 |
| **Summe** | **208** | **58** | **120** | **48** | **134** | **264** | **832** |

## 5. Restpunkte ohne ungesicherte Umdeutung

- Die letzten 33 Markieraufgaben wurden in V23 fachlich geprüft und zugeordnet. 29 direkte Originaltext-Spannen, eine vollständige zitierte Textpassage und drei bewusst getrennte Auswahlfelder (siehe V23); kein generischer Markierpfad verbleibt im aktuellen Katalog.
- Alle Reihenfolge- und Wortbauaufgaben nutzen jetzt fachlich zugeordnete Heftfelder. Die verbleibenden generischen Markier-, Auswahl- und Schreibfamilien können weiter fachlich spezialisiert werden; die vorhandenen initialen Layoutprüfungen bleiben davon getrennt.
- Satzzeichenpaare wurden in V21 fachlich überprüft; bei neutralen Imperativen sind Punkt und Ausrufezeichen als zulässige Satzenden akzeptiert. Siehe V21 unten.
- Die reflexive Satzglied-Aufgabe mit nicht zusammenhängendem „sich aus“ wird nicht automatisch in einen falschen Originalsatz umgeformt.
- Katalogweite Layoutprüfung zeigt Anfangszustände; systematische Eingabe-/Fehler-/Transferprüfung aller 832 Aufgaben sowie physische Android- und Screenreader-Abnahme bleiben eigenständige Prüfaufträge. Die bisherigen gestuften Hilfen sind nicht für jede generische Familie gleich granular. Keine empirische Wirksamkeit aus Softwaretests ableiten.

## V13 – Einzahl und Mehrzahl

12 bisher generische Klasse-2-Aufgaben mit exakt vorhandenem Quelltext `Ein/Eine … – viele …` verwenden das bewährte V11-Heftfeld; keine Sollanzahl von Bausteinen, keine vorgegebene Lösung. 11 prüfen eine Umlaut-/Doppellautalternative, eine die Mehrzahlendung (Kind → Kinder). Unterschiedliche beobachtete Fehler erhalten abgestufte, altersgerechte Hinweise; vorhandener Entwurfssubtyp und adaptive Kategorie wordBuilding bleiben unverändert. Drei zusätzliche Tests (alle zwölf Originalquellen, echte Fehler/Korrektur/Resume/Transfer und 320/200-Lerncheck) in `test/german_spelling_transform_test.dart`; der vollständige Katalog-Audit erwartet 12 neue Spezialprojektionen, 18 generische Builder und unverändert 832 IDs. Die oben dokumentierten V12-Sweeps beziehen sich auf die geprüfte V12-Basis; die V13-Ausführung wird separat nach tatsächlicher Mac-Prüfung dokumentiert.

## V14 – ABC und Wörterbuch

36 vorhandene alphabetische Wortlisten mit exakt passender Quellliste und eindeutiger deutscher Wörterbuchreihenfolge (Groß-/Kleinschreibung neutral, Umlaute als Grundvokal; Gleichstände nicht umdeuten) nutzen ein nummeriertes Heftfeld ohne leere Zielslots. Autorisierte Antworten unverändert. Restliche Wörter behalten die gemischte Originalreihenfolge; genau bereits sortierte Quellen werden einmal rotiert, damit keine Lösung vorgezeigt wird. Aus der ersten falsch absteigenden benachbarten Wortfolge wird nur die beobachtete Vergleichsstrategie abgeleitet (Anfangsbuchstabe, späterer Unterschied, kürzeres Präfix), keine konkreten Wörter oder richtigen Paare. Optionale aktuelle Fehlerart im kompatiblen Entwurf, bestehende adaptive Kategorie alphabeticalOrder unverändert. Vier Tests für alle 36 Quellen, Hintvarianten, reale Fehler/Entwurf/Transfer und 320/200%-Assessment; 84 generische Reihenfolgeaufgaben, unverändert 832 Aufgaben. Mac-Ausführung noch separat zu verifizieren.

## V15 – Satzbau und trennbare Verben

24 vorhandene Satzordnungsaufgaben (12 K1, 12 K3) verwenden das echte eigene Satzfeld, nur der selbst gebaute Satz erscheint mit großem Satzanfang und bei vollständiger Auswahl einem Punkt. Keine leeren Zielplätze. Die ursprüngliche Wortliste bleibt gemischt; bereits gelöste Originalquellen werden umgekehrt. Bei K1 wird ausdrücklich ein Satz mit handelnder Person/Sache am Anfang gefordert, damit gültige freie Topikalisierungen nicht als allgemeine Grammatikfehler bewertet werden. K3 verlangt den vorhandenen vorgegebenen Anfang, direkt nach dem Verb die handelnde Person und das trennbare Verb. 4 tatsächlich zulässige Mittelfeldvarianten zusätzlich anerkannt (Bücherei/Buch, ihrem Bruder/eine Geschichte, den Kindern/eine Geschichte, wieder/das Licht); alle ursprünglichen Antworten und IDs erhalten. Hinweise trennen falschen geforderten Anfang, Verbposition, abgetrennten Verbteil und sonstige Anordnung; nur nach Abgabe, keine Diagnose aus unvollständiger Auswahl (Prüfen bleibt erst bei vollständiger Auswahl aktiviert). Optionaler kompatibler aktueller Fehler, bestehende adaptive wordOrder-Kategorie. 60 generische wordOrder und unverändert 832 Aufgaben. Drei neue Tests für alle 24, tatsächliche Fehler/Resume/akzeptierte alternative Folgeantwort und 320/200%-Assessment; noch tatsächliche Mac-Ausführung zu dokumentieren.

## V16 – schriftliche Handlungsreihenfolge

24 vorhandene schriftliche Arbeitsschrittlisten K3/K4 (kein Hörtext) mit Originalthema und eigenen nummerierten Satzzeilen, keine leeren Zielplätze. Wo die gemischte Originalauswahl selbst eine zulässige Folge wäre, wird ausschließlich die Quellliste gedreht. Aufgaben wurden auf sachliche Abhängigkeiten geprüft: unabhängige Vorbereitungsschritte (z. B. Teebeutel vor/nach Wassereingießen, Brief beschriften/Briefmarke aufkleben, Material und Fragestellung, Notizen und Lesestelle) dürfen in sinnvoller Reihenfolge variieren; alle ursprünglichen Antworten bleiben als erste gültige Variante erhalten. Für Kakao konkretisiert der Arbeitsauftrag das Erwärmen im Topf; Rühren darf vor dem Erwärmen oder nach dem Eingießen erfolgen. Als falsch gelten nur Abfolgen, die gegen die für die konkrete Methode geprüften Abhängigkeiten verstoßen. Die Hilfe unterscheidet den ersten nicht möglichen Schritt bzw. späteren nicht möglichen Schritt anhand **aller** akzeptierten Präfixe, ohne richtige Lösung oder konkretes Paar vorzugeben. Optionaler aktueller Subtyp im kompatiblen Entwurf, unveränderte textSequence-Erstversuchs-/Transferlogik. Drei neue Tests (24 Originalquellen/Varianten, reale unterschiedliche Fehler/Resume/Transfer, 320/200%-Glyphen) und alte Protokolltest-Annahme fachlich korrigiert, weiterhin falsche und unvollständige Abläufe geprüft. 36 generische wordOrder, 832 IDs unverändert. Tatsächliche Mac-Prüfung gesondert dokumentieren.

## V17 – Grundwort, Wortfamilie und weitere Prüfwortformen

Alle 18 bisher generischen Wortbau-Aufgaben fachlich geprüft: 12 K1 Wortbildung (8 Beschreibungen, 4 Bildaufgaben mit unveränderter zugänglicher Originalbeschreibung), 2 K2 Wortfamilien und 4 K4 Prüfwortformen. 14 nutzen die gemeinsame Heftdarstellung mit ausschließlich eigenen Wortbausteinen und eigenem Wort auf Schreiblinie (keine Zielslots). Eindeutige autorisierte Segmentierung, abgestufte Hinweise bei unvollständiger/verdrehter/falscher Auswahl, Wortstamm-, Laut- und Verlängerungshinweise ohne Sollwort; vorhandenes optional kompatibles Baustein-Fehlerfeld und adaptive Kategorie wordBuilding bleiben erhalten. Vier Prüfwörter erweitern das V11-Ausgangswort/Zielform-Heftfeld auf 11: Wälder, Tage, Räder, Fahrten. Bei Fahrt prüft das ergänzte Prüfwort Fahrten tatsächlich den letzten Laut, anders als fahren allein. Vollständige ursprüngliche Antworten/IDs und frei gespeicherte Baustein-Entwürfe bleiben gültig; kein Wechsel zur starren letzten Buchstabenlücke. 0 generische Wortbau-Aufgaben, 832 IDs unverändert. Drei neue Tests (14 Originalquellen + 4 Prüfwortformen, reale Fehler/Resume/Transfer und 320/200%-Assessment), vorhandene Prüfworttests angepasst. Mac-Ausführung gesondert dokumentieren.

## V18 – Hörnacherzählung und Präsentationsreihenfolge

36 bisher generische Ordnungsaufgaben (24 gehörte Geschichten K2/K3, 12 Präsentationsstrukturen K3) geprüft. Originale Hörtexte und Zusammenfassungen stimmen in der eindeutig erzählten Abfolge überein; anders als freie Sachabläufe keine frei erfundenen Zusatzreihenfolgen. Der Hörtext wird weder sichtbar noch als Semantik-Label präsentiert. Die gemischten Zusammenfassungsoptionen werden erst nach erfolgreicher Rückkehr der vorhandenen manuellen/automatischen Audiowiedergabe freigegeben, nicht nach bestätigtem tatsächlichen Hören (nicht messbar). Bei fehlgeschlagener Wiedergabe klare Fehlermeldung und gleicher erneut nutzbarer Hörknopf; kein stummes Scheitern und keine vorzeitige Transcript-Anzeige. Eigene nummerierte Reihenfolge ohne leere Sollslots, eventuell zufällig korrekt gemischte Optionen neutral rotiert. Unterschiedliche Hilfe für falsch gehörten Anfang vs. spätere Folge, je passend zu Geschichte/Vortrag, ohne konkrete Lösung. Vorhandene textSequence-Diagnose und Bewertung unverändert, optionaler kompatibler Playbackstatus, alte Teilantworten/Fehlversuche bleiben sichtbar/fortsetzbar. Keine Aussage, dass ein Kind tatsächlich gehört hat. Vier Tests für alle 36, Playbackfehler/Retry/ausstehender Callback und kein sichtbarer Hörtext, zwei reale Fehler/Resume/Transfer und 320/200%-Assessment; opt-in Layoutaudit prüft Höraufgaben zusätzlich nach simuliertem erfolgreichen Audio-Callback. 0 generische Wortbau- und 0 generische Reihenfolgeaufgaben, unverändert 832 IDs. Mac-Ausführung noch separat dokumentieren.

## V19 – Wortarten direkt im Satz

36 vorhandene K2-Wortartenmarkierungen (12 Nomen mit Artikel, 12 Adjektive, 12 Verben) fachlich geprüft: sämtliche Original-Satzteile rekonstruieren genau den gegebenen Satz, einschließlich prädikativer Adjektive; keine Mehrdeutigkeit der vorhandenen gültigen Mengen festgestellt. Native mehrzeilige anklickbare Satzteile, ausschließlich eigene Unterstreichung, Originalsatz einmal und Satzpunkt nicht Teil der Prüfung. Individuelle fehlende, zusätzliche oder vertauschte Markierungen erhalten unterschiedliche altersgerechte erste/zweite Hinweise (Artikelprobe, Eigenschaftsprobe auch nach Verb, Verbprobe mit ich/du), keine vorgegebenen Antwortwörter. Bestehende Diagnose-/Entwurfs-/Erstversuchslogik unverändert. Vier Tests für 36 Originalquellen, unterschiedliche Hinweise, reale Fehler/Resume/Transfer und 320/200%-Glyphen; vorhandene Verbmarkierungs-Tests auf den echten neuen Touchpfad aktualisiert. 117 generische Markieraufgaben, unverändert 832 IDs. Mac-Ausführung noch gesondert dokumentieren.

## V20 – Selbstlautbuchstaben direkt im Wort

12 vorhandene K1-Wortmarkierungen fachlich geprüft: sämtliche Buchstaben rekonstruieren das unveränderte Originalwort einschließlich Großschreibung, einzigartige Positionen in diesem Katalog. Doppellaute wie in Maus, Eis und Auto als zwei geschriebene Selbstlautbuchstaben, nicht fälschlich zwei getrennte gehörte Laute. Arbeitsauftrag präzisiert auf „Selbstlautbuchstaben“, ursprüngliche Antworten und IDs unverändert. Native mindestens 48px Touchflächen in originaler Buchstabenreihenfolge, eigene Unterstreichung und Auswahlsemantik, keine vorab gefärbten Sollbuchstaben. Beobachtete fehlende/extra/gemischte Markierungen steuern unterschiedliche zweistufige Hinweise auf Buchstaben/Lautnamen bzw. Doppellaut, ohne Lösungsvorschuss. Entwurf, Diagnose- und Transferlogik bleiben erhalten. Vier Tests für Originalquellen, Hinweise, reale Fehler/Resume/Transfer und 320/200%-Glyphen/Touch; 105 generische Markieraufgaben, unverändert 832 IDs. Mac-Ausführung noch gesondert dokumentieren.


## V21 – Satzart und Satzzeichen im eigenen Satz

24 vorhandene K2-Paaraufgaben (12 Satzart, 12 Zeichensetzung) aus zwei Katalogen. Unveränderte vollständige Satzquelle, eigene Satzendzeichen auf Schreiblinie, getrenntes eigenes Feld für Satzart; keine Vorbelegung und keine Sollfarben. Arbeitsauftrag präzisiert, dass Aussagen ohne besonderen Nachdruck gemeint sind (Punkt), Fragen enden mit Fragezeichen, neutrale Aufforderungen können mit Punkt oder Ausrufezeichen enden. Alle ursprünglichen kanonischen Antwortpaare und IDs unverändert, genau die fachlich zulässige zweite Imperativ-Variante erweitert die Auswahlbewertung. Fehlervergleich gegen alle gültigen Paare. Konkrete Rückmeldung und zweistufige Denkstrategie zu fehlendem Feld, Mehrfachwahl, nur Satzart falsch, nur Satzzeichen falsch oder beidem; optionaler kompatibler aktueller Fehleruntertyp im Entwurf, bestehende adaptive selection-Kategorie, erster Fehlversuch und unabhängige Evidenz bleiben erhalten. Vier neue Tests für alle 24 Originalpaare/Alternativen, fünf Hinweiszweige, echte unterschiedliche Fehler/Resume/Transfer und 320/200%-Glyphen; Vorlese-Callback enthält Originalsatz. 81 verbleibende generische Markieraufgaben, unverändert 832 IDs. Mac-Ausführung noch gesondert dokumentieren.


## V22 – Hörverstehen, Gesprächsregeln, Hauptaussagen und Argumente

48 vorhandene Hörmarkierungen aus drei Katalogen, je 12 pro Kompetenz. Alle Originalhörtexte, vier Optionen, zwei autorisierten Auswahlwerte und IDs geprüft; keine neue Quelle und keine Änderung der Lösungen. Gemeinsamer V18-Audio-Callback-Gate: Optionen erst nach erfolgreich zurückgekehrtem Auto-/manuellem Playback, bei Fehler verständlicher Retry; das beweist nicht tatsächliches Hören. Kein vollständiger Hörtext auf Bildschirm oder im Semantik-Label. Neutrale gemischte native mehrzeilige Markierkarten, eigene Unterstreichung und Auswahlsemantik. Detailfragen unterscheiden fehlende Information und irrelevante Information zur gestellten Frage; Gesprächsregeln betreffen hilfreiches Verhalten in der gehörten Situation (nicht Wortlaut), Hauptaussagen den Zusammenfassungskern, Argumente die ausdrücklich genannten Gründe. Je drei tatsächliche Fehlerarten erhalten fachlich spezifische Rückmeldung und zweistufige Denkstrategie. Bestehende adaptive Auswahlfehler, Erstversuchs-/Transferlogik, Entwurfsformat inklusive V18-Playbackflag bleiben erhalten; alte Teilantworten und Fehler erlauben Fortsetzung. Vier zusätzliche Tests (alle 48, 4x3 Hintpfade, Audioausfall/Rückkehr ohne Transcript, reale Fehler/Legacy-Resume/Transfer und 320/200%-Assessment). Zwei vorhandene Touchtests auf den neuen nativen Buttonpfad aktualisiert; opt-in Layoutaudit prüft auch nach synthetischer Audio-Rückkehr. 33 generische Markieraufgaben verbleiben, unverändert 832 IDs. Mac-Ausführung noch gesondert dokumentieren.


## V23 – Satzglieder und Textstellen im unveränderten Original

Die letzten 33 Markieraufgaben geprüft: 24 Satzglied-Frageproben (K3/K4) und fünf K2-Leseaufgaben besitzen eindeutige auswählbare, zusammenhängende Textspannen; der vollständige Originaltext inklusive nicht auswählbarer Satzteile, originaler Großschreibung und Satzzeichen bleibt erhalten. Eine Spannenprojektion ist nur zulässig, wenn jede originale Option wortgrenzengenau einmal im Text gefunden wird und sich die Spannen nicht überschneiden; Bewertungswerte bleiben unverändert. Treffzeit konkretisiert als genaue Uhrzeit, nicht Wochentag. Eine vollständige K4-Inferenzpassage mit schließendem Anführungszeichen wird nun ebenfalls direkt markiert (41 statt 40 volle Passagen). Drei bewusst getrennte Heft-Auswahlfelder: Schwimmtag und Büchereibuch enthalten bewusst nicht im Text gegebene Distraktoren, reflexives „sich aus“ ist nicht zusammenhängend und darf nicht als falsche zusammenhängende Textspanne erscheinen. Originaltext bleibt sichtbar, Optionen sind eigene native mehrzeilige Markierkarten. Fachdifferenzierte obere Fehlerrückmeldung und je zwei Denkhinweise für fehlende, zusätzliche und gemischte Markierungen, Frageprobe bzw. Textbeleg, keine Lösung; bestehende Entwurfs-/Auswahlfehler-/Erstversuchslogik unverändert. Fünf neue Tests für alle 29 Projektionen, drei getrennte Aufgaben und Zitat, Fehlerstrategien, echte Fehler/Resume/Transfer, getrennte Distraktoren und 320/200%-Glyphen; zwei bestehende Testdateien aktualisieren reale Touchpfade bzw. Katalogprojektion. Alle 264 Markieraufgaben haben jetzt einen fachlich zugeordneten Heftpfad, alle 832 IDs unverändert. Mac-Ausführung noch gesondert dokumentieren.


## V24 – Hörwahl mit individueller Kontrast- und Inhaltsstrategie

Alle 58 vorhandenen Einzelwahl-Höraufgaben geprüft: 20 Anlaute, sechs Detailinformationen, sechs Gesprächsregeln, acht Nacherzählungen, sechs Präsentationsaufträge, sechs Diskussionen, sechs Hauptaussagen. Originaltexte, drei Antwortoptionen, kanonische Antwort und IDs unverändert. Bisher waren die Wahloptionen vor Wiedergabe sichtbar; nun V18/22 gemeinsamer Audio-Callback-Gate mit Retry, kein vollständiger Hörtext im sichtbaren oder semantischen Quellfeld, keine Behauptung tatsächlichen Hörens. Große native Buchstabenfelder für Anlaute, mehrzeilige Wahlkarten für andere Kompetenzen; vorhandene direkte Einzelauswahl und Bewertung erhalten. Beobachteter falscher Buchstabe unterscheidet z. B. Luftstoß bei ähnlichen Verschlusslauten, Stimmklang bei F/W, Artikulationsort oder Selbstlaut; bei übrigen 38 Aufgaben wurden die konkreten Originaldistraktoren fachlich eingeordnet (z. B. fehlender Grund versus bloße Selbstbehauptung, unpassende Reihenfolge versus fehlender Kern). Unterschiedliche Rückmeldungen/erste und zweite Denkstrategie ohne Antwortvorschuss. Optionaler kompatibler aktueller Fehleruntertyp im Entwurf, bestehende adaptive letterSound/listening-Kategorien und unabhängige Evidenz bleiben erhalten. Fünf neue Tests für alle 58 und alle 116 Distraktoren, Fehler/Retry/kein Transcript, zwei tatsächliche unterschiedliche Anlautfehler und Resume/Transfer, begründete Diskussion und 320/200%-Glyphen; drei alte Testdateien aktualisieren echte Hör-/Timing- und Hilfewege. Opt-in Layoutaudit prüft die Hörwahl automatisch über das bereits verwendete requiresPlayback-Prädikat. Keine generische listeningChoice verbleibt, alle 832 IDs unverändert. Mac-Ausführung noch gesondert dokumentieren.


## V25 – Satzproduktion, Satzverbindungen und Textüberarbeitung

48 vorhandene Schreibaufgaben geprüft: 24 freie Satzproduktionen K2/K3, 12 Satzverbindungen und 12 Textüberarbeitungen K4. Originale Wörter/Satzbausteine auf eigener neutraler Heftfläche, getrennte ursprüngliche Ausgangssätze bzw. ungekürzter Ausgangstext. Eigenes Textfeld wächst mit der Eingabe statt den Text nach drei Zeilen zu verstecken; V12 zugängliche externe Beschriftung sowie Schlüssel, Schreibentwurf und direkte Bewertung bleiben erhalten. Alle ursprünglichen Antwortvarianten und IDs bleiben; 45 einzeln geprüfte zusätzliche exakte grammatisch vertretbare Antworten (u. a. Objektvoranstellung, Reihenfolge zulässiger Satzglieder, Pronomen oder wiederholter Name bei Satzverbindung, alternative Platzierung geforderter Zeitwörter und optionales Komma vor „und“ zwischen selbstständigen Sätzen). Keine freie grammatische KI-Bewertung: weitere gültige Paraphrasen können außerhalb der endlichen Antwortliste liegen; deshalb keine Diagnose aus bloßer Nichtübereinstimmung. Bekannte beobachtete Fehler (Groß-/Kleinschreibung, Endzeichen, Kommas, kombinierte Orthografie/Zeichen, fehlendes/zusätzliches Wort, Wortfolge) erhalten spezifische gestufte Hinweise; bei Satzverbindungen fehlendes gefordertes Verbindungswort bzw. Verbposition und Inhaltsprüfung, bei Überarbeitung noch vorhandene alte Formulierung, fehlendes Ersatz-/Fürwort bzw. fehlende Reihenfolgemarker. Keine vorgegebene Ziellösung, optionaler kompatibler aktueller Fehleruntertyp im Entwurf und bestehende adaptive Kategorien/Erstversuchslogik. Fünf neue Tests für alle 48, genaue zusätzliche Formen, spezifische Fehler, tatsächliche zwei Fehler/Resume/Transfer und 320/200%-Glyphen des eigenen langen Texts. Keine generische typedText verbleibt, alle 832 IDs unverändert. Mac-Ausführung noch gesondert dokumentieren.


## V26 – Prüfwort, Satzart, Satzzeichen und wörtliche Rede als Regelwahl

Alle 208 Einzelwahlaufgaben inventarisiert (Kompetenzen siehe vollständige Matrix oben). Zunächst 26 kohärente Sprachregel-/Orthografieaufgaben: acht Prüfwort- bzw. Strategiewahlen (K3/K4), sechs Satzart-, sechs Satzzeichenwahlen (K2) und sechs Zeichensetzungswahlen der wörtlichen Rede (K4). Originaltexte, Antwortoptionen, kanonische Lösungen und IDs bleiben erhalten. Bei den zwei Warnrufen „Stopp“ und „Pass auf“ präzisiert der Auftrag deutlichen Nachdruck, bei zwei neutral gemeinten Aussagesätzen fehlenden besonderen Nachdruck; so bleibt der geforderte Punkt bzw. das Ausrufezeichen eindeutig, ohne eine allgemeine Regel zu behaupten, neutrale Aufforderungen müssten immer so enden. Originalsatz mit ausschließlich eigenem Satzendzeichen auf Schreiblinie, sonst eigene native mehrzeilige Wahlfelder; aktuelle eigene Fehlwahl sichtbar/unterstrichen und semantisch ausgewählt, keine Sollmarkierung. Prüfwortfehler unterscheiden unveränderte Endform, ungeeignete Zusammensetzung, nicht verwandtes Wort, bloßen Artikelwechsel und schnelleres Sprechen. Satzend-/Satzartfehler prüfen die tatsächlich gewählte Absicht; wörtliche Rede unterscheidet Zeichen am Übergang, Lage des Satzendes sowie fehlendes Komma bei nachgestelltem Begleitsatz. Zwei gestufte Denkstrategien und passende obere Rückmeldung ohne Lösungsvorschuss; optionaler kompatibler aktueller Wahlwert im Entwurf, bestehende adaptive Kategorien spelling, directSpeechPunctuation und endingPunctuation werden bei diesen beobachteten Fehlern verwendet (Satzart weiter ohne erfundene neue Fehlerkategorie). Erstversuchs-/Transferlogik und direkte Einzelauswahl bleiben. Fünf neue Tests für alle 26, sämtliche 52 konkreten Distraktoren, reale unterschiedliche Fehler/Resume/Transfer, Satzende, wörtliche Rede und 320/200%-Glyphen.

Noch 182 Einzelwahlaufgaben: Worterkennung 24, Wortfamilien/zusammengesetzte Wörter je zehn; Subjekt/Prädikat, Satzglieder, Verbzeiten, Leseinferenz, Textreihenfolge und Wörterbuch je acht; Anfangslaut, Selbstlaut/Mitlaut, ABC, Silben, Wortbildung, Satzverständnis, Nomen/Artikel, Einzahl/Mehrzahl, Adjektiv, Verb, Verbbeugung, Textinformation, Kernaussage, Satzverbindungen und Textüberarbeitung je sechs. Darunter sind fachlich passende Wahlaufgaben, die keine erzwungene Umdeutung benötigen; ihre konkreten Hilfen werden separat überprüft. Alle 832 IDs unverändert. Mac-Ausführung noch gesondert dokumentieren.


## V27 – Bild-Wort-Erkennung, Wortfamilien und zusammengesetzte Wörter

44 weitere vorhandene Einzelwahlaufgaben geprüft: alle 24 Bild-Wort-Erkennungen K1, zehn Wortfamilien (sechs Einzelwörter, vier Dreiergruppen) K2–K4 und zehn zusammengesetzte Wörter K3/K4 (Zerlegung, Grund-/Bestimmungswort und Bedeutung). 24 eigene deterministische native Vektorillustrationen genau derselben Originalmotive anstelle fontabhängiger Emoji-Glyphen; keine neue semantische Quelle, ursprüngliche zugängliche Beschreibung als Semantik-Label und unveränderte Vorlese-/unabhängige Leseevidenz. Echte eigene Wortwahl in großen nativen Karten; zuletzt ausgewählte Fehlantwort sichtbar/unterstrichen, keine Lösung vorab. Worterkennung betrachtet die konkreten schriftlichen Unterschiede zwischen tatsächlicher Fehlwahl und Zielwort (Anfang, Mitte, Ende oder mehrere Stellen), gibt keine Zielbuchstaben preis und behauptet nicht, welche Denkstrategie das Kind benutzt hat. Wortfamilien unterscheiden bloße Themenassoziation, gleiche Endung, gemischte Gruppe und nicht verwandtes Wort. Zusammengesetzte Wörter unterscheiden falschen ersten/mittleren/letzten Teil einer Zerlegung, falsche Grundbedeutung, unpassenden bestimmenden Wortteil und falschen Bedeutungszusammenhang; ursprüngliche Fugenformen unverändert. V26 gemeinsame eigene Auswahl/Entwurfswiederaufnahme und direkte Bewertung wiederverwendet, bestehende wordRecognition-Evidenz sowie wordBuilding bei konkret falscher Zerlegung; keine neue inferierte Kategorie aus bloß thematischer/semantischer Fehlwahl. 88 konkrete Distraktoren, je differenzierte obere Rückmeldung und zweistufige Denkstrategie. Fünf neue Tests für alle 44, tatsächliche Leseanfang-/Lesemittefehler mit Resume und unabhängigem Bildtransfer, Themen-/Familienwahl, Komposita-Zerlegung sowie 320/200%-Glyphen langer Dreiergruppen. Vorhandene Lesesemantik- und Touch-Regressionen auf den tatsächlichen Bildpfad und erreichbare Buttons aktualisiert. Eine echte Roboto-Vorschau zeigte fehlende Emoji-Glyphen; alle 24 Motive werden deshalb garantiert ohne Textfont per Canvas gezeichnet. Rastertest prüft alle 24 IDs und unterschiedliche nichtleere Pixeldaten einschließlich neutralem Fallback. Alle ursprünglichen 832 IDs und Antworten unverändert.

Noch 138 Einzelwahlaufgaben: je acht Subjekt/Prädikat, Satzglieder, Verbzeiten, Leseinferenz, Textreihenfolge und Wörterbuch (48); je sechs Anfangslaut, Selbstlaut/Mitlaut, ABC, Silben, Wortbildung, Satzverständnis, Nomen/Artikel, Einzahl/Mehrzahl, Adjektiv, Verb, Verbbeugung, Textinformation, Kernaussage, Satzverbindungen und Textüberarbeitung (90). Mac-Ausführung noch gesondert dokumentieren.


## V28 – Subjekt/Prädikat, Satzgliedfragen und Verbzeiten

24 weitere vorhandene Einzelwahlaufgaben geprüft: je acht Subjekt/Prädikat, Satzgliedfragen und Verbzeiten. 14 Originalgrammatiksätze haben ausschließlich eindeutig einmal vorkommende, nicht überlappende Wahlspannen; V23 exakte Projektion wiederverwendet, feste nicht auswählbare Wörter und originale Großschreibung/Satzzeichen bleiben sichtbar. Die Wahl ist direkt im Satz möglich, keine zweite Optionskopie und keine vorab markierte Lösung. Zwei Aufgaben mit nicht zusammenhängendem vollständigem Prädikat („ruhen sich aus“, „bereitet vor“) behalten getrennte Wahlfelder neben ihrer unveränderten Satzquelle; kein nicht existierender zusammenhängender Satzteil wird behauptet. Sechs originale Verb-Lückensätze zeigen ausschließlich die eigene zuletzt gewählte Form an der gegebenen Lücke, zwei reine Zeitformfragen behalten den vollständigen Ausgangssatz. Alle ursprünglichen Antwortwerte und IDs unverändert.

Alle 48 konkreten Distraktoren fachlich eingeordnet: gewählte Rolle (Subjekt, Prädikat, Zeit, Ort, Weg/Richtung, Mittel, Objekt, Weise oder kombinierte Umstände) bzw. tatsächlich gewählte Gegenwart, Vergangenheit, Zukunft, Grundform, unpassende Person/Zeit, falsches Hilfsverb oder einfache Vergangenheitsform statt Perfekt. Obere Rückmeldung und zweistufige Denkstrategie anhand der tatsächlich gewählten Form/Gruppe, keine Zielantwort und keine Diagnose aus einem Einzelversuch. V26 kompatibler aktueller Wahlwert in Entwurf, sichtbare eigene Markierung, native Semantik und direkte Einzelwahl/Erstversuchs-/Transferlogik wiederverwendet. Keine neue erfundene adaptive Kategorie für Satzglieder oder Zeitformen; bestehende kompetenzbezogene Lernhistorie bleibt erhalten. Fünf neue Tests für alle 24 und alle 48 Distraktoren, exakt rekonstruierte 14 Quellen, reale zwei Fehler/Resume/Transfer, eigene Verb-Lücke, getrenntes mehrteiliges Prädikat und 320/200%-Glyphen. V27 native Vektorbilder unverändert.

Noch 114 Einzelwahlaufgaben: je acht Leseinferenz, Textreihenfolge und Wörterbuch (24); je sechs Anfangslaut, Selbstlaut/Mitlaut, ABC, Silben, Wortbildung, Satzverständnis, Nomen/Artikel, Einzahl/Mehrzahl, Adjektiv, Verb, Verbbeugung, Textinformation, Kernaussage, Satzverbindungen und Textüberarbeitung (90). Alle 832 IDs unverändert. Mac-Ausführung noch gesondert dokumentieren.


## V29 – Artikel, Einzahl/Mehrzahl, Adjektive, Verben und Verbbeugung

30 weitere Original-Einzelwahlaufgaben K2 geprüft, je sechs pro Kompetenz. Sechs Artikelaufgaben zeigen die eigene zuletzt gewählte Artikelform in der unveränderten Nomen-Lücke; sechs Mehrzahlaufgaben zeigen die ursprüngliche Einzahl und eine getrennte eigene Mehrzahl auf Schreiblinie ohne vorgegebene Lösung. Sämtliche Mehrzahl-Distraktoren sind echte Mehrzahlformen eines anderen Nomens, nicht falsch gebildete Mehrzahlen des gesuchten Nomens: deshalb gezielte Bedeutungs-/Wortstammprüfung statt unterstelltem Umlaut- oder Endungsfehler. Zwölf Adjektiv-/Verberkennungen nutzen V23/V28 exakt projizierte originale zusammenhängende Wahlspannen, übrige Satzwörter sichtbar, keine zweite Optionskopie. Bei „Der warme Kakao schmeckt gut.“ konkretisiert der Auftrag die Eigenschaft direkt beim Nomen; keine unberechtigte Markierung des außerhalb der Originaloptionen stehenden „gut“. Sechs Verbbeugungsaufgaben setzen ausschließlich die eigene Fehlwahl an die ursprüngliche Lücke und zeigen die ursprüngliche Grundform separat.

Alle 60 tatsächlichen Distraktoren fachlich eingeordnet: gewählte Artikelform in der Grundform Einzahl, Mehrzahl eines anderen Nomens, Nomen/Name vs Verb vs Angabe der Art und Weise, tatsächliche Verbform (ich, du, er/sie/es/ihr, du/3. Person, Grundform bzw gleichlautende Mehrzahlform). Eigenes Ergebnis, abgestufte passende Rückmeldung/Denkstrategie, kompatibler aktueller Wahlwert, native Semantik und unveränderte Erstversuchs-/Transferlogik wiederverwendet; keine erfundene adaptive Kategorie. Sämtliche ursprünglichen Antworten und IDs unverändert, V27 24 Vektorillustrationen unverändert. Sechs neue Tests für alle 30/60, zwölf exakte Quellen, konkrete zwei Verbformfehler/Resume/Transfer, Artikel- und Mehrzahllücken, direkte Wortartfehler sowie 320/200%-Glyphen; ältere Artikel-UI-Tests auf tatsächlichen neuen Pfad und erreichbare Buttons aktualisiert.

Noch 84 Einzelwahlaufgaben: je acht Leseinferenz, Textreihenfolge und Wörterbuch (24); je sechs Anfangslaut, Selbstlaut/Mitlaut, ABC, Silben, Wortbildung, Satzverständnis, Textinformation, Kernaussage, Satzverbindungen und Textüberarbeitung (60). Alle 832 IDs unverändert. Mac-Ausführung noch gesondert dokumentieren.


## V30 – Buchstaben, ABC, Sprechsilben und Wortbausteine

30 weitere Original-Einzelwahlaufgaben K1 geprüft, jeweils sechs Buchstaben-Lautzuordnungen, Selbstlaut-/Mitlautwahl, ABC, Sprechsilben und Wortbildung. Die sechs bisher als Lautwahl bezeichneten Aufgaben zeigen tatsächlich nur kleine wiederholte Buchstaben (z. B. „lll“) und besitzen kein Originalaudio. Arbeitsauftrag präzisiert die schriftliche Klein-/Großbuchstabenzuordnung mit selbst gesprochenem Laut, keine Behauptung einer Hördiagnose und keine unzuverlässige synthetische Phonemaufnahme. Die 20 tatsächlich auditiven Anlaut-Aufgaben aus V24 bleiben davon getrennt. Großbuchstabenwahl mit neutral großen nativen Karten; tatsächliche gewählte Selbstlaut-/Mitlautbuchstaben fachlich korrekt unterschieden, Auftrag eindeutig auf geschriebene Buchstaben präzisiert. Sechs ABC-Aufgaben besitzen jeweils drei verschiedene Anfangsbuchstaben. Die ursprüngliche Wortliste ist zugleich die Optionsliste; statt doppelter und teilweise bereits sortierter Quelle einmalige neutral präsentierte Wahlwörter.

Sechs Sprechsilben-Aufgaben zeigen zunächst nur unmarkierte Wörter. Erst nach tatsächlicher Fehlwahl und nur bei aktivierter Hilfe erscheint die Sprechprobe des **gewählten falschen Wortes**, mit dessen korrekten Sprechsilben und Bögen; nicht als eigene Segmentierungsleistung dargestellt, keine Bögen der Zielantwort, Lerncheck bleibt neutral. Konkret weniger bzw mehr als geforderte Sprechsilben werden unterschieden. Sechs Wortbildungs-Aufgaben zeigen unveränderte geschriebene Bausteine (z. B. R · o · t) in einzelnen Heftfeldern und ausschließlich die eigene Fehlwahl auf Schreiblinie; Auftrag präzisiert geschriebene Bausteine statt Behauptung isolierter gesprochener Laute. Tatsächlicher Unterschied am Anfang, in der Mitte, der Reihenfolge oder mehreren Stellen steuert getrennte zwei Stufen. Alle 60 Distraktoren geprüft, keine vorgegebene Lösung, V26 eigene Auswahl/Entwurf/Erstversuchs-/Transferlogik wiederverwendet; vorhandene adaptive Kategorien alphabeticalOrder/wordBuilding genutzt, keine neue Hördiagnose. Ursprüngliche IDs/Kanonik/Optionen und 24 V27 Vektorillustrationen unverändert. Sechs neue Tests für alle 30/60, zwei reale Bausteinfehler/Resume/Transfer, weniger/mehr Silben und eigene Sprechprobe, einmalige ABC-Liste, visuelles Lautzeichen ohne Audiogate sowie 320/200%-Glyphen und Lerncheck ohne Sprechprobe. Generischer Feedback-Regressionsfall weiterhin explizit mit noch generischer Leseaufgabe geprüft.

Noch 54 Einzelwahlaufgaben: je acht Leseinferenz, Textreihenfolge und Wörterbuch (24); je sechs Satzverständnis, Textinformation, Kernaussage, Satzverbindungen und Textüberarbeitung (30). Alle 832 IDs unverändert. Mac-Ausführung noch gesondert dokumentieren.


## V31 – Satzverstehen, Textinformation, Schlussfolgern, Textreihenfolge und Kernaussage

34 weitere vorhandene Einzelwahlaufgaben: je sechs Satzverständnis, Textinformation und Kernaussage sowie je acht Leseinferenz und Textreihenfolge. Ungekürzter Originaltext auf ruhiger, linksbündiger Heftfläche; getrennte native eigene Antwortwahl, keine vorab markierten Belege und unveränderte Vorlese-/unabhängige Leseevidenz. Literalverständnis unterscheidet nicht erwähnte Orts-/Sach-/Handlungs-/Fortbewegungsangabe gegenüber einer tatsächlich erwähnten anderen Person, späterem Ereignis oder Zeit einer anderen Handlung. Inferenz unterscheidet mit wichtigen Hinweisen unvereinbare Vermutung von einer Vermutung ohne ausreichende Belege; kein Anspruch auf sichere Tatsachen aus einem Hinweis. Textreihenfolge unterscheidet frühere/spätere/nicht beschriebene Schritte sowie eine unpassende Anfangs-/Abhängigkeitsfolge; Kernaussage bloßen Stichwort-/Themenwechsel von unbelegter neuer Behauptung. Alle 68 tatsächlich vorhandenen Distraktoren fachlich eingeordnet und an unterschiedliche Rückmeldungen/gestufte Denkstrategien gebunden, ohne Zielantwort.

Die zwei K4-Aufgaben mit kodierten Schrittfolgen behalten unveränderte Originalkennzeichen/Antwortdaten, zeigen die vollständigen Schritte in neutral gemischten Zeilen statt der bereits geordneten Quelle, und ausschließlich die eigene Fehlwahl auf einer Schreiblinie. Katalog-Ausleihe wird als Suche mit dem Katalog präzisiert. Bei der vorhandenen Pflanzaufgabe bleibt der kanonische Code 1–2–3–4 auf ausdrücklichen Erhalt der Antwortwerte bestehen; die Kennzeichen werden ausdrücklich als Labels, nicht Reihenfolge bezeichnet, und die gemischte Darstellung zeigt keine Antwortfolge. Eine mögliche Zahlenmuster-Abkürzung bleibt bei dieser authored Codierung ein dokumentierter Inhaltsgrenzfall, nicht als validierte Reihenfolgen-Diagnose ausgegeben. V26 kompatibler aktueller Wahlwert, sichtbare eigene Auswahl, Erstversuchs-/Transferlogik wiederverwendet; textSequence als bestehende adaptive Kategorie bei beobachteter falscher Reihenfolge, keine künstliche neue Diagnose für sonstige Leseantworten. Fünf neue Tests für alle 34/68, reale spätere/nicht erwähnte Information mit Resume und unabhängigem Transfer, Schlussfolgerungen, kodierte Reihenfolge und 320/200%-Glyphen. Alte generische Feedback- und Quellen-Tests auf den echten Pfad aktualisiert. Alle 832 IDs/Kanonik und 24 V27 Bilder erhalten.

Noch 20 Einzelwahlaufgaben: acht Wörterbuch, sechs Satzverbindungen, sechs Textüberarbeitung. Mac-Ausführung noch gesondert dokumentieren.

## V32 – Abschluss der Einzelwahl-Inventarisierung (01.01.2027)

- Alle letzten **20 Einzelwahlaufgaben** wurden fachlich zugeordnet: 8 Wörterbuch (2 ABC-Reihenfolge mit gemeinsamem Anfang, 4 Grundform, 2 Leitwortbereiche), 6 Satzverbindungen und 6 Textüberarbeitungen. Die bestehenden akzeptierten Antworten, IDs, Aufgabenarten und Optionen bleiben erhalten. Zwei Arbeitsaufträge präzisieren die gemeinte Ursache/Folge bzw. Zeitfolge, ohne das Ziel-Verbindungswort vorzugeben.
- Wörterbuch: Die ABC-Wörter erscheinen einmal in der gemischten Auswahl; Grundform/Leitwortbereich zeigen eine neutrale Schreiblinie mit ausschließlich der eigenen zuletzt falsch gewählten Antwort. Leitwortbereiche werden fachlich nach zu frühem Ende bzw. zu spätem Anfang unterschieden. Grundform-Hilfe unterscheidet gebeugtes Verb, gesteigertes Adjektiv und verwandtes Nomen; keine neue adaptive Diagnose aus einer bloßen Grundform-Multiple-Choice-Antwort.
- Satzverbindung: Das unveränderte Satzgefüge zeigt erst nach tatsächlichem Fehlversuch das eigene Verbindungswort in der Lücke. Die Hilfe unterscheidet anhand der tatsächlichen Wahl Gegenüberstellung, Alternative, Zeit, Ursache/Folge und Nebensatz-Stellung. Bei der Überarbeitung bleibt der ursprüngliche Text vollständig sichtbar; die eigene ausgewählte vollständige Fassung bleibt als native Auswahl markiert. Fehlerhilfe unterscheidet unveränderte Wiederholung, bloße Stichwörter, falsche Reihenfolge, ungenaue oder fehlende Handlung. Es wird keine Musterlösung im Denkhinweis gezeigt.
- 40 tatsächliche Katalogdistraktoren sind explizit abgebildet; gleicher sachlicher Fehlertyp erhält die gleiche Strategie, nicht künstlich unterschiedliche Hilfe. Wiederverwendung des bestehenden V26-Entwurfs `currentRuleChoiceAnswer` und der individuellen gestuften Hilfe. Die vorhandenen Kategorien alphabetische Reihenfolge (nur ABC/Leitwort), Satzverbindung und Textrevision werden beim tatsächlichen Fehlversuch verwendet; keine neue langfristige Kategorie. Bewertung, angenommene Antworten, selbstständige Erstversuche, Fortschritt und Transfer bleiben über die bestehende Lernlogik verbunden.
- **Abschluss-Abgleich:** 832 eindeutige IDs über sechs Interaktionen (208 Einzelwahl, 58 Hörwahl, 120 Ordnen, 48 Schreiben, 134 Bauen, 264 Markieren) sind im Modelltest mit den vorhandenen Projektionsbedingungen explizit zugeordnet; der Test erwartet keine generischen Restpfade und prüft auch Klassifizierbarkeit jedes tatsächlichen Einzelwahl-Distraktors. Gezielte echte Interaktions- und Layouttests in `test/german_editing_choice_workbook_test.dart`: zwei Fehlwahlen, Entwurf/erneutes Öffnen, eigene Lücke, selbstständige Folgeübung, Leitwort- und Überarbeitungsfehler, 320px/200% vollständige Glyphen und neutraler Lerncheck. Diese Prüfungen sind **keine** vollständige individuelle Fehlerprüfung aller 832 Aufgaben oder empirische Evaluation der Lernwirkung. Früher tatsächlich ausgeführte V12-Layout-Sweeps bleiben getrennte Evidenz; die V32-Verifikation läuft auf dem vorhandenen autorisierten Mac und wird in STATUS ergänzt.

```sh
flutter test test/german_editing_choice_workbook_test.dart test/german_workbook_catalog_audit_test.dart test/german_rule_choice_workbook_test.dart test/german_answer_feedback_test.dart
```

## V33 – wiederkehrende Leseschlussfolgerungen gezielt fördern

- V31 unterscheidet beim unmittelbaren Fehler eine dem Text widersprechende von einer nicht belegten Vermutung, bislang ohne dauerhaften Fehlerbeleg. Nur für diese tatsächlich gewählten Distraktoren der acht Einzelwahl-Inferenzaufgaben wird `readingInferenceEvidence` als erster Fehler gespeichert. Kein Befund aus Einzelantwort, keine neue Kategorie für übrige Lesefehler, keine Auswertung vorlesegestützter Antworten als selbstständige Belege.
- Der vorhandene Fokus-Analyzer verlangt unverändert zwei verschiedene Fehler-Aufgaben innerhalb von 21 Tagen. Er bevorzugt anschließend frische Inferenz-Markieraufgaben (Belege zu einer vorgegebenen Schlussfolgerung); nach einem selbstständigen, mindestens 12 Stunden späteren Beleg wechselt er auf frische Inferenz-Einzelwahl (eigene Schlussfolgerung). Zwei verschiedene, noch nicht als Fehlerbelege verwendete Einzelwahlaufgaben müssen selbstständig und verzögert gelöst werden. Wiederholung der falschen Originalaufgaben oder bloße Belegmarkierung löst den Fokus nicht auf. Kein Wechsel in unverbundene Kompetenzen. Vorhandenes Spacing und Aufgabenplanung werden genutzt, kein zweites Lernsystem.
- Neue Prüfung `test/german_inference_focus_test.dart`: konkrete echte Katalog-IDs, einzelne/repetitive bzw. vorgelesene Fehler, unmittelbare und verzögerte Hilfs-/Transferbelege, tatsächlich gerankte Kompetenz-Runde, 320px/200% Fehlwahl, Hinweise, Entwurf/History-Roundtrip und echte Abschlussresultate. Keine Aussage über empirische Lernwirkung. Mac-Flutter-Lauf durch die integrierende Prüfung, keine neue Cloud-SDK-Initialisierung.
