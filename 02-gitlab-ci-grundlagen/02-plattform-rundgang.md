# Rundgang durch die GitLab Plattform

![Die GitLab-Plattform im Ueberblick](bilder/04-plattform-bereiche.svg)

## Ziel

  * Die wichtigsten Bereiche eines GitLab-Projekts kennenlernen
  * Verstehen, wie Repository, Pipelines und Runner zusammenspielen

## Voraussetzung

  * Projekt `pipeline-training` aus der Uebung "Erste Pipeline"

## Hintergrund: Die drei Grundbausteine

| Baustein | Aufgabe | Wo in GitLab? |
|----------|---------|---------------|
| Git Repository | Speichert Code und die Datei `.gitlab-ci.yml` | **Code** |
| CI/CD Pipeline | Beschreibt, WAS passieren soll (Stages, Jobs) | **Build** -> **Pipelines** |
| Runner | Fuehrt die Jobs aus, WO es passiert | **Settings** -> **CI/CD** -> **Runners** |

Ablauf: Push -> GitLab liest `.gitlab-ci.yml` -> GitLab erzeugt eine Pipeline ->
ein freier Runner holt sich die Jobs ab, fuehrt sie aus und meldet das Ergebnis zurueck.

## Schritt 1: Pipeline mit Informationen ueber die Umgebung

  * **Build** -> **Pipeline editor**
  * Inhalt ersetzen durch:

```
stages:
  - info

runner-info:
  stage: info
  image: alpine:3.20
  script:
    - echo "Projekt = $CI_PROJECT_PATH"
    - echo "Projekt-URL = $CI_PROJECT_URL"
    - echo "Pipeline-URL = $CI_PIPELINE_URL"
    - echo "Runner = $CI_RUNNER_DESCRIPTION"
    - echo "Runner-Tags = $CI_RUNNER_TAGS"
    - echo "Image/OS:"
    - head -2 /etc/os-release
    - uname -a
    - echo "Registry = $CI_REGISTRY_IMAGE"
```

  * Committen und das Job-Log oeffnen

Neu gegenueber der ersten Uebung: `image: alpine:3.20` legt fest, in welchem
Docker-Image der Job laeuft. Im Log steht jetzt ein Alpine Linux statt `ruby:3.1`.

## Schritt 2: Rundgang durch die Bereiche

Klicke dich durch die linke Seitenleiste und beantworte die Fragen:

| Bereich | Frage |
|---------|-------|
| **Code** -> **Repository** | Welche Dateien liegen im Repository? |
| **Code** -> **Branches** | Welcher Branch ist der Default-Branch? |
| **Build** -> **Pipelines** | Wie viele Pipelines gab es bisher? Welche ist die neueste? |
| **Build** -> **Jobs** | Welche Jobs liefen, und wie lange haben sie gedauert? |
| **Settings** -> **CI/CD** -> **Runners** | Welche Runner stehen deinem Projekt zur Verfuegung? |
| **Settings** -> **CI/CD** -> **Variables** | Gibt es schon Variablen? (kommt in einer spaeteren Uebung) |
| **Deploy** -> **Container Registry** | Ist schon ein Image da? (kommt im Docker-Block) |

## Schritt 3: Predefined Variables

GitLab stellt jedem Job viele Variablen bereit, die mit `CI_` beginnen.
Suche im Job-Log die Werte fuer:

  * Pfad deines Projekts (`CI_PROJECT_PATH`)
  * Namen des Runners (`CI_RUNNER_DESCRIPTION`)
  * Adresse der Container Registry (`CI_REGISTRY_IMAGE`)

Die komplette Liste steht in der Dokumentation unter "Predefined CI/CD variables reference".

## Zusammenfassung

  * Der **Code** liegt im Repository, die **Beschreibung** der Pipeline in `.gitlab-ci.yml`
  * Der **Runner** ist ein getrennter Baustein, den GitLab pro Job auswaehlt
  * Jeder Job laeuft in einer frischen Umgebung: Docker-Image + ausgechecktes Repository
  * Mit `CI_*`-Variablen kann ein Job herausfinden, wo und in welchem Kontext er laeuft

## Aufraeumen

Nichts zu tun.
