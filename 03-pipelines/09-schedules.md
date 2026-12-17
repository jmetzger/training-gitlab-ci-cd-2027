# Pipeline Schedules: Pipelines zeitgesteuert starten

## Ziel

  * Zwei Zeitplaene mit unterschiedlichen Aufgaben anlegen
  * Ueber eine Variable steuern, welcher Job bei welchem Zeitplan laeuft
  * Die typischen Stolperfallen kennen

## Voraussetzung

  * Projekt `pipeline-training` aus Block 2
  * Kurzer Einstieg in Schedules: [Trigger und Parameter, Schritt 4](05-trigger-und-parameter.md)

## Hintergrund

Ein Pipeline Schedule startet die Pipeline eines Branches oder Tags nach einem Cron-Ausdruck.
Jeder Schedule kann eigene Variablen mitgeben. So bedient **eine** `.gitlab-ci.yml` mehrere Aufgaben.

![Zwei Schedules, eine Pipeline-Datei](bilder/16-pipeline-schedules.svg)

Die fuenf Felder des Cron-Ausdrucks: Minute, Stunde, Tag im Monat, Monat, Wochentag (0 = Sonntag).

| Cron | Bedeutung |
|------|-----------|
| `0 3 * * *` | jeden Tag um 3:00 |
| `0 4 * * 0` | sonntags um 4:00 |
| `30 6 * * 1-5` | Montag bis Freitag um 6:30 |
| `0 3 1 * *` | am 1. jedes Monats um 3:00 |

## Schritt 1: Variablen fuer Schedules erlauben

  * **Settings** -> **CI/CD** -> Abschnitt **Variables**
  * **Minimum role to use pipeline variables**: `Developer`
  * **Save changes**

Steht hier `No one allowed`, lassen sich am Schedule keine Variablen anlegen oder aendern
(ueber die API: `403 Forbidden`).

## Schritt 2: Pipeline-Datei

  * **Build** -> **Pipeline editor**, Inhalt ersetzen:

```
stages:
  - test
  - wartung

variables:
  AUFGABE: "keine"

build-job:
  stage: test
  script:
    - echo "Normaler Build nach einem Push"
  rules:
    - if: $CI_PIPELINE_SOURCE != "schedule"

nachttest:
  stage: test
  script:
    - echo "Schedule = $CI_PIPELINE_SCHEDULE_DESCRIPTION"
    - echo "AUFGABE = $AUFGABE"
    - echo "Lange Tests laufen jetzt"
  rules:
    - if: $CI_PIPELINE_SOURCE == "schedule" && $AUFGABE == "nachttest"

aufraeumen:
  stage: wartung
  script:
    - echo "Schedule = $CI_PIPELINE_SCHEDULE_DESCRIPTION"
    - echo "AUFGABE = $AUFGABE"
    - echo "Alte Dateien werden geloescht"
  rules:
    - if: $CI_PIPELINE_SOURCE == "schedule" && $AUFGABE == "aufraeumen"
```

  * Committen

**Erwartet:** Die Pipeline nach dem Push hat nur `build-job`.

## Schritt 3: Zwei Schedules anlegen

  * **Build** -> **Pipeline schedules** -> **New schedule**

Erster Schedule:

```
Description:                  nachttest
Interval Pattern:             Custom, 0 3 * * *
Cron timezone:                Berlin
Select target branch or tag:  main
Variables:                    AUFGABE = nachttest
```

Zweiter Schedule, die Variable hat **absichtlich einen Tippfehler**:

```
Description:                  aufraeumen
Interval Pattern:             Custom, 0 4 * * 0
Cron timezone:                Berlin
Select target branch or tag:  main
Variables:                    AUFGABE = aufraumen
```

## Schritt 4: Sofort testen

Niemand wartet bis 3 Uhr: In der Liste der Schedules auf das **Play**-Symbol
(**Run pipeline schedule**) klicken. Das geht hoechstens einmal pro Minute.

  * Schedule `nachttest` starten

**Erwartet:** Eine Pipeline mit genau einem Job `nachttest`:

```
Schedule = nachttest
AUFGABE = nachttest
Lange Tests laufen jetzt
```

## Schritt 5: Fehlerfall

  * Schedule `aufraeumen` starten

**Erwartet:** Unter **Build** -> **Pipelines** erscheint **keine** neue Pipeline.
Keine Regel passt, also hat die Pipeline keine Jobs und wird nicht angelegt.
Auf diese Art faellt ein Schedule lange nicht auf.

  * Schedule bearbeiten (Stift-Symbol), Variable auf `aufraeumen` korrigieren, speichern
  * Nach einer Minute erneut starten

**Erwartet:** Eine Pipeline mit dem Job `aufraeumen`.

## Schritt 6: Wie oft laeuft ein Schedule wirklich?

  * Beim Schedule `nachttest` das Muster auf `*/5 * * * *` (alle 5 Minuten) aendern und speichern
  * In der Liste die Spalte **Next Run** ansehen

**Erwartet:** Auf gitlab.com im Free-Tarif liegt der naechste Lauf erst zur naechsten vollen Stunde.
Laut GitLab-Doku sind dort hoechstens 24 Pipelines pro Schedule und Tag moeglich,
ausserdem hoechstens 10 Schedules pro Projekt.

  * Das Muster wieder auf `0 3 * * *` zuruecksetzen

## Zusammenfassung

| Thema | Merken |
|-------|--------|
| Job nur im Schedule | `rules: if: $CI_PIPELINE_SOURCE == "schedule"` |
| Mehrere Aufgaben | pro Schedule eine eigene Variable |
| Welcher Schedule? | `CI_PIPELINE_SCHEDULE_DESCRIPTION` |
| Keine passende Regel | es entsteht keine Pipeline |
| Rechte | die Pipeline laeuft mit den Rechten des Schedule-Besitzers |
| Besitzer weg | Schedule wird inaktiv, ein Maintainer kann ihn uebernehmen (**Take ownership**) |

## Aufraeumen

  * Beide Schedules loeschen (**Build** -> **Pipeline schedules** -> Muelleimer)

## Referenz

  * https://docs.gitlab.com/ci/pipelines/schedules/
