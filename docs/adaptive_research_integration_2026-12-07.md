# Adaptive Lernforschung: Umsetzung 07.12.2026

## Grundsatz

Die Forschung motiviert die Gestaltung der Lernmechanismen; sie validiert **nicht**
automatisch diese konkrete Implementierung. Deshalb sind Diagnosesicherheit,
selbstständige Leistung und beobachtete Fehlerfolgen voneinander getrennt.
Alle neuen Berechnungen laufen lokal; keine Kinder-Daten werden übertragen.

## Vorhandenes beibehalten

- Rechenblitz: Mikrokompetenzen, Hilfestufen, unabhängige Evidenz,
  Fehlermuster, Grundlagen-Förderpfade, Transfer und Reviews 2/7/14 Tage.
- Wortblitz: Fehlerkategorien, gestufte fachliche Hilfen, Rechenblitz-unabhängige
  Deutsch-Lernziele, differenzierte Aufgaben und Wiederholung.

## Ergänzungen im gemeinsamen Entwicklungszweig

**Wortblitz**

- Ein sicher eingestuftes Lernziel wird nach 2 Tagen geprüft, wenn bisher nur
  unmittelbare selbstständige Erfolge vorliegen. 7 Tage erst nach Erfolgen an
  mindestens zwei mit >=2 Tagen Abstand getrennten Tagen; 14 Tage erst bei
  mindestens drei entsprechend getrennten Tagen und >=7 Tagen Gesamtspanne.
- Ein aktueller selbstständiger Fehler erfordert eine Bestätigung nach einem Tag.
  Vorlesen gilt **nicht** als unabhängiger Lesebeleg und verlängert kein
  Wiederholungsintervall.
- Lernlandkarte unterscheidet den Kompetenzzustand von der **Beleglage**
  (noch kein Nachweis / im Aufbau / durch zeitlichen Abstand bestätigt /
  Bestätigung nötig / Wiederholung fällig).
- Fehler-Musterzählung ignoriert mit Vorlesen unterstützte Leseantworten.
- Nur nach **wiederholten** passenden Fehlerarten auf verschiedenen Aufgaben
  wird die Überprüfung einer fachlich passenden Vorläuferkompetenz in der
  Aufgabenplanung bevorzugt; unpassende Voraussetzungen bleiben unberührt.
- Nach Fehlern bei derselben Aufgabe an zwei unterschiedlichen Tagen innerhalb
  einer Woche wird eine andere Aufgabe desselben Lernziels bevorzugt, statt
  dieselbe bekannte Antwort jeden Tag zu wiederholen.
- Nach mehreren Fehlversuchen zeigt die Hilfeleiter gegebenenfalls einen
  passenden Grundlagenhinweis statt lediglich die zweite Hilfe zu wiederholen.
  Der Hinweis ist eine **Hypothese**, keine Diagnose.

**Rechenblitz**

- Hilfegrad und Hilfe-Kennzeichen werden bei neu gespeicherter Mikro-Evidenz
  konsistent behandelt. Auch widersprüchliche historische Einträge mit
  Hilfegrad >0 werden beim Laden **nicht** mehr als selbstständig gewertet.
- Fehlerversuche mit anschließender anderer, selbstständiger Aufgabe werden
  pro Kompetenz rein **beschreibend** ausgewertet. Gleiches Format/Modus,
  gleicher Zahlenraum/Klassenstufe und höchstens 30 Minuten Abstand sind
  erforderlich; unterstützte Versuche und identische Aufgaben werden
  ausgeschlossen.
- Die Lernlandkarte zeigt nur ab drei vergleichbaren Übergängen, wie viele
  nächste Aufgaben richtig waren. Reaktionszeit-Verlangsamung wird zwar
  erfasst, aber **nicht** zur Einstufung des Kindes genutzt.

## Bewusst nicht umgesetzt

- Keine automatische Deutung von langsamen Antworten als Defizit.
- Keine erzwungene tägliche Selbsteinschätzung der Antwortsicherheit.
- Kein frei formulierendes LLM-Feedback für Kinder.
- Keine zusätzliche Diagnose aufgrund eines einzigen Fehlers.
- Keine neuen Cloud-Abhängigkeiten, kein automatisches APK-Deployment.

## Ausstehende wissenschaftliche Validierung

1. A/B-Vergleich von festen und adaptiven Review-Abständen bei gleicher Übungszeit.
2. Unabhängige Nachtests nach 7, 14 und 21 Tagen statt reiner Trainings-Trefferquote.
3. Überprüfung, ob diagnostische Grundlagenaufgaben späteres selbstständiges
   Lösen besser erklären als einfache Richtig/Falsch-Signale.
4. Überprüfung der Fehlerfolgemetrik nach Aufgabe, Vorwissen und Schwierigkeit.
