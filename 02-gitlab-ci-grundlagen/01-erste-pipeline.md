# Erste Pipeline

## Ziel

  * Ein Projekt auf gitlab.com anlegen
  * Die erste Pipeline mit dem Pipeline Editor schreiben und starten
  * Pipeline, Job und Job-Log kennenlernen

## Hintergrund

  * Eine Pipeline wird in der Datei `.gitlab-ci.yml` im Hauptverzeichnis des Repositories beschrieben
  * Sobald die Datei existiert, startet bei jedem Push automatisch eine Pipeline
  * Ein **Runner** fuehrt die Jobs aus. Auf gitlab.com stehen dafuer **Shared Runner** bereit,
    du musst nichts installieren

![Vom Push zum Job-Log](bilder/01-vom-push-zum-job.svg)

## Schritt 1: Projekt anlegen

  * Bei gitlab.com einloggen
  * Oben links auf **+** -> **New project/repository** -> **Create blank project**
    (oder direkt: https://gitlab.com/projects/new)
  * Einstellungen:

```
Project name:           pipeline-training
Project URL:            dein Benutzername (unter "Users" auswaehlen, z.B. training.tn5)
Visibility Level:       Public
Initialize repository
with a README:          angehakt
```

  * Das Feld **Project URL** ist nicht vorbelegt. Waehle dort **deinen Benutzernamen**, nicht eine Gruppe.

  * **Create project** klicken

## Schritt 2: Pipeline im Pipeline Editor anlegen

  * Im Projekt links: **Build** -> **Pipeline editor**
  * Auf der leeren Seite die Karte **Start building** ("Write your own") anklicken
  * Den gesamten Inhalt ersetzen: im Editor **Strg+A**, dann den folgenden Text **einfuegen (Strg+V)**.
    Nicht abtippen: Beim Tippen rueckt der Editor automatisch ein und zerstoert dabei die Einrueckung.

```
stages:
  - build

hallo-job:
  stage: build
  script:
    - echo "Hallo von GitLab CI/CD"
    - pwd
    - ls -la
    - echo "Commit $CI_COMMIT_SHORT_SHA auf Branch $CI_COMMIT_REF_NAME"
```

  * Unten auf **Commit changes** klicken (Branch **main**)

So wird aus der Datei eine Pipeline:

![Von der Datei zur Pipeline](bilder/02-von-der-datei-zur-pipeline.svg)

## Schritt 3: Pipeline beobachten

  * Links: **Build** -> **Pipelines**
  * Die Pipeline laeuft automatisch an (Status: **running**, dann **passed**)
  * Auf die Pipeline-Nummer klicken -> du siehst den Job `hallo-job` in der Stage `build`
  * Auf den Job klicken -> das **Job-Log** oeffnet sich

![Das Job-Log lesen](bilder/03-job-log-lesen.svg)

Im Log siehst du (gekuerzt):

```
Running with gitlab-runner ...
Preparing the "docker+machine" executor
Using Docker executor with image ruby:3.1 ...
$ echo "Hallo von GitLab CI/CD"
Hallo von GitLab CI/CD
$ pwd
/builds/training.tn1/pipeline-training
$ ls -la
...
Job succeeded
```

Was fuer Fragen kann man damit beantworten?

  * Welcher Runner hat den Job ausgefuehrt? (oben im Log)
  * In welchem Docker-Image lief der Job? (`ruby:3.1` ist der Standard, wenn kein `image:` angegeben ist)
  * Wo liegt dein Code im Job? (`/builds/<user>/<projekt>`, das Repository ist bereits ausgecheckt)

## Schritt 4: Eigene Aenderung

  * **Code** -> **Repository** -> `.gitlab-ci.yml` -> **Edit**
  * Fuege unter `script:` eine weitere Zeile hinzu:

```
    - echo "Das ist meine eigene Zeile"
```

  * Committen -> es startet automatisch eine neue Pipeline
  * Pruefe im Job-Log, dass deine Zeile erscheint

## Zusammenfassung

| Begriff | Bedeutung |
|---------|-----------|
| Pipeline | Ein kompletter Durchlauf, wird bei einem Push automatisch gestartet |
| Stage | Ein Abschnitt der Pipeline (hier: `build`) |
| Job | Eine Aufgabe in einer Stage (hier: `hallo-job`) |
| script | Die Shell-Befehle, die der Job ausfuehrt |
| Runner | Der Rechner, der den Job ausfuehrt (hier: Shared Runner von gitlab.com) |

## Tipp: Stolperfalle Doppelpunkt

  * In YAML bedeutet `: ` (Doppelpunkt mit Leerzeichen) "Schluessel: Wert"
  * Steht so etwas in einem `script`-Eintrag ohne Anfuehrungszeichen um die ganze Zeile,
    meldet GitLab einen Fehler

```
# Fehler: wird als Schluessel/Wert gelesen
    - echo "Branch: $CI_COMMIT_BRANCH"

# Richtig: die ganze Zeile in einfache Anfuehrungszeichen
    - 'echo "Branch: $CI_COMMIT_BRANCH"'

# Oder: ohne Doppelpunkt-Leerzeichen
    - echo "Branch = $CI_COMMIT_BRANCH"
```

Fehler dieser Art zeigt der Pipeline Editor direkt an (Reiter **Validate**).

## Aufraeumen

Nichts zu tun. Das Projekt `pipeline-training` benutzen wir in den folgenden Uebungen weiter.
