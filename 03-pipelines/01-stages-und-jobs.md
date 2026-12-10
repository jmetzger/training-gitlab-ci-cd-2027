# Stages und Jobs

## Ziel

  * Verstehen, wie `stages` die Reihenfolge einer Pipeline bestimmen
  * Sehen, dass Jobs derselben Stage parallel laufen
  * Wissen, was bei einem fehlgeschlagenen Job passiert, und wie `allow_failure` hilft

## Voraussetzung

  * Projekt `pipeline-training` aus Block 2

## Hintergrund

  * `stages:` legt die **Reihenfolge** fest
  * Jobs **innerhalb einer Stage** laufen **parallel**
  * Die naechste Stage startet erst, wenn **alle** Jobs der vorigen Stage erfolgreich waren

![Aufbau einer Pipeline](bilder/01-stages-aufbau.svg)

## Schritt 1: Eine Pipeline mit drei Stages

  * **Build** -> **Pipeline editor**, Inhalt ersetzen:

```
stages:
  - pretest
  - build
  - test
  - deploy

build-job:
  stage: build
  script:
    - echo "Baue die Anwendung ..."
    - sleep 5

test-unit:
  stage: pretest
  script:
    - echo "Unit-Tests laufen ..."
    - sleep 3

test-lint:
  stage: test
  script:
    - echo "Lint laeuft ..."
    - sleep 3

test-security:
  stage: test
  script:
    - echo "Security Test laeuft ..."
    - sleep 10

deploy-job:
  stage: deploy
  script:
    - echo "Deploy ..."
```

  * Committen, dann **Build** -> **Pipelines** -> neueste Pipeline oeffnen

Du siehst drei Spalten (Stages). In der Spalte `test` stehen **zwei** Jobs,
beide starten gleichzeitig. `deploy-job` startet erst, wenn beide fertig sind.

**Erwartet:** Pipeline Status **passed**, alle vier Jobs gruen.

## Schritt 2: Ein Job schlaegt fehl

  * Aendere `test-lint` so:

```
test-lint:
  stage: test
  script:
    - echo "Lint findet Fehler"
    - exit 1
```

  * Committen und die Pipeline ansehen

**Erwartet:**

```
build-job    passed
test-unit    passed
test-lint    failed
deploy-job   skipped
```

  * Pipeline Status: **failed**
  * `deploy-job` wurde **uebersprungen** (skipped), weil die Stage davor nicht fehlerfrei war
  * Das Job-Log von `test-lint` endet mit `ERROR: Job failed: exit code 1`

![Ein Job schlaegt fehl](bilder/02-job-fehlgeschlagen.svg)

Ein Skript-Befehl, der mit einem Exit-Code ungleich 0 endet, laesst den Job fehlschlagen.

## Schritt 3: Fehler erlauben mit allow_failure

Manche Pruefungen sollen warnen, aber nicht blockieren. Dafuer gibt es `allow_failure`:

```
test-lint:
  stage: test
  allow_failure: true
  script:
    - echo "Lint findet Fehler"
    - exit 1
```

  * Committen und die Pipeline ansehen

**Erwartet:**

```
build-job    passed
test-unit    passed
test-lint    failed (allowed to fail, orange Warnung)
deploy-job   passed
```

  * Pipeline Status: **passed** (bei GitLab mit Warnhinweis)
  * `deploy-job` laeuft trotzdem

![allow_failure](bilder/03-allow-failure.svg)

## Zusammenfassung

| Schluesselwort | Wirkung |
|----------------|---------|
| `stages` | Reihenfolge der Abschnitte |
| `stage` (im Job) | In welchen Abschnitt der Job gehoert |
| Jobs in einer Stage | laufen parallel |
| Job schlaegt fehl | Folge-Stages werden uebersprungen |
| `allow_failure: true` | Fehler ist erlaubt, Pipeline laeuft weiter |

Wird `stages` weggelassen, gelten die Standard-Stages `.pre`, `build`, `test`, `deploy`, `.post`.

## Aufraeumen

Nichts zu tun. Im naechsten Schritt aendern wir dieselbe Datei weiter.
