# Needs: Jobs ohne Stage-Wartezeit starten

## Ziel

  * Verstehen, warum Stages manchmal unnoetig bremsen
  * Mit `needs` Abhaengigkeiten zwischen einzelnen Jobs festlegen

## Voraussetzung

  * Projekt `pipeline-training` aus Block 2

## Hintergrund

  * Normalerweise wartet eine Stage auf **alle** Jobs der vorigen Stage
  * Mit `needs:` sagt ein Job: "Ich brauche nur diese Jobs, danach darf ich sofort starten"
  * Die Pipeline wird dadurch ein Graph (DAG) statt einer starren Abfolge von Stages
  * Die Stages bleiben in der Datei erhalten, sie bestimmen nur noch die Darstellung

![Stages gegen needs](bilder/10-stages-gegen-needs.svg)

## Schritt 1: Pipeline mit einem langsamen und einem schnellen Zweig

  * **Build** -> **Pipeline editor**, Inhalt ersetzen:

```
stages:
  - build
  - test
  - deploy

build-langsam:
  stage: build
  script:
    - echo "Langsamer Build"
    - sleep 40

build-schnell:
  stage: build
  script:
    - echo "Schneller Build"
    - sleep 2

test-schnell:
  stage: test
  needs:
    - build-schnell
  script:
    - echo "Test hinter dem schnellen Build"
    - sleep 2

test-langsam:
  stage: test
  needs:
    - build-langsam
  script:
    - echo "Test hinter dem langsamen Build"
    - sleep 2

deploy-job:
  stage: deploy
  needs:
    - test-schnell
    - test-langsam
  script:
    - echo "Deploy"
```

  * Committen und die Pipeline sofort oeffnen und **live** beobachten

## Schritt 2: Ergebnis lesen

Gemessene Zeiten bei einem Testlauf (Uhrzeit der Job-Starts und -Enden):

```
build-langsam   start 11:08:36   ende 11:09:22
build-schnell   start 11:08:36   ende 11:08:53
test-schnell    start 11:08:55   ende 11:09:20    <- startet NACH build-schnell, waehrend build-langsam noch laeuft
test-langsam    start 11:09:23   ende 11:09:48
deploy-job      start 11:09:50   ende 11:10:04
```

![Zeitachse mit needs](bilder/11-needs-zeitachse.svg)

  * `test-schnell` startet, sobald `build-schnell` fertig ist, und muss **nicht** auf `build-langsam` warten
  * Ohne `needs` haetten beide Test-Jobs erst nach `build-langsam` gestartet
  * `deploy-job` braucht beide Tests und startet deshalb zuletzt

Darstellung im Browser: In der Pipeline-Ansicht gibt es die Option **Job dependencies**
(Schalter oben rechts). Damit werden die `needs`-Beziehungen als Linien gezeichnet.

## Schritt 3: Zum Vergleich ohne needs

  * Entferne alle `needs:`-Bloecke und committe
  * Beobachte: Die Test-Jobs starten jetzt erst, wenn `build-langsam` fertig ist

## Zusammenfassung

| Ohne `needs` | Mit `needs` |
|--------------|-------------|
| Stage wartet auf alle Jobs der vorigen Stage | Job wartet nur auf die genannten Jobs |
| Einfach, starr | Schneller, aber mehr Pflege |
| Reihenfolge allein durch `stages` | Reihenfolge durch den Graphen |

Wann lohnt sich `needs`? Wenn die Pipeline unabhaengige Zweige hat
(z.B. Frontend und Backend) oder ein langsamer Job die ganze Stage aufhaelt.

## Aufraeumen

Nichts zu tun.
