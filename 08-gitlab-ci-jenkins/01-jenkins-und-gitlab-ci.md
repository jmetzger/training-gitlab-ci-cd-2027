# GitLab CI und Jenkins

![Jenkins und GitLab CI im Vergleich](bilder/jenkins-gitlab-architektur.svg)

## Ziel

  * Die Unterschiede zwischen Jenkins und GitLab CI benennen
  * Ein Jenkinsfile in eine `.gitlab-ci.yml` uebersetzen
  * Wissen, wie eine Migration in Schritten ablaeuft

## Hintergrund: Die Unterschiede

| Thema | Jenkins | GitLab CI |
|-------|---------|-----------|
| Was ist es? | Eigener Automatisierungsserver | Teil der GitLab-Plattform |
| Wo liegt der Code? | Woanders (GitHub, GitLab, Bitbucket ...), Jenkins holt ihn | Im selben System wie die Pipeline |
| Pipeline-Datei | `Jenkinsfile`, deklarativ (`pipeline { }`) oder scripted (`node { }`), beides auf Groovy-Basis | `.gitlab-ci.yml` (YAML) |
| Wege, eine Pipeline zu bauen | Viele (Freestyle-Job als aeltere Form, Declarative, Scripted, Plugins), gewachsen ueber Jahre | Wenige, vorgegebene ("opinionated") |
| Start der Pipeline | Der Git-Server ruft per Webhook Jenkins auf, Jenkins holt dann den Code | Pipeline entsteht im selben System, in dem der Push ankommt |
| Ausfuehrung | Controller und Agents (Nodes) | GitLab und Runner |
| Erweiterung | Plugins | Eingebaute Funktionen, `include`, Templates |
| Zugangsdaten | Credentials im Jenkins | CI/CD-Variablen (Masked), im Projekt oder in der Gruppe |
| Betrieb | Du betreibst und aktualisierst Jenkins und die Plugins | Auf gitlab.com betreibt GitLab die Plattform, Runner stellt GitLab oder du |
| Ergebnis am Merge Request | Ueber Plugin oder Webhook | Direkt im Merge Request |

Die Struktur ist gleich: Stages, Jobs, Schritte. Neu ist vor allem YAML statt Groovy-Syntax.

Zu den zwei Formen im Jenkinsfile: Laut Jenkins-Doku ist die **deklarative** Form die neuere und bietet mehr Syntaxhilfen. Die **scripted** Form ist flexibler, weil sie freies Groovy erlaubt. Das Beispiel unten ist deklarativ. Welche Form im eigenen Haus ueblich ist, haengt vom Team ab. Das fragen wir die Teilnehmer.

## Hintergrund: Jenkinsfile und .gitlab-ci.yml

![Jenkinsfile und .gitlab-ci.yml](bilder/jenkinsfile-zu-gitlab-ci.svg)

## Schritt 1: Das Jenkinsfile lesen

Das Jenkinsfile (deklarative Form, Datei [01-jenkinsfile-uebersetzen/Jenkinsfile](01-jenkinsfile-uebersetzen/Jenkinsfile)) baut, testet und deployt:

```
pipeline {
  agent { docker { image 'alpine:3.20' } }

  environment {
    DEPLOY_ENV = 'dev'
  }

  stages {
    stage('Build') {
      steps {
        sh 'echo "Build laeuft"'
        sh 'echo "Version 1" > version.txt'
      }
    }
    stage('Test') {
      steps {
        sh 'cat version.txt'
      }
    }
    stage('Deploy') {
      when { branch 'main' }
      steps {
        sh 'echo "Deploy nach $DEPLOY_ENV"'
      }
    }
  }

  post {
    always  { echo 'Pipeline ist fertig' }
    failure { echo 'Pipeline ist fehlgeschlagen' }
  }
}
```

Frage an die Gruppe: Welche Zeile gehoert zu welchem GitLab-Schluesselwort? Die Grafik oben hilft.

## Schritt 2: Die Uebersetzung

  * **Build** -> **Pipeline editor**, Inhalt ersetzen:

```
image: alpine:3.20

stages:
  - build
  - test
  - deploy

variables:
  DEPLOY_ENV: "dev"

build:
  stage: build
  script:
    - echo "Build laeuft"
    - echo "Version 1" > version.txt
  artifacts:
    paths:
      - version.txt

test:
  stage: test
  script:
    - cat version.txt

deploy:
  stage: deploy
  rules:
    - if: $CI_COMMIT_BRANCH == "main"
  script:
    - echo "Deploy nach $DEPLOY_ENV"

# post { failure } -> Job in der Stage .post, nur wenn ein Job fehlschlug
meldung-bei-fehler:
  stage: .post
  when: on_failure
  script:
    - echo "Pipeline ist fehlgeschlagen"
```

  * Committen und die Pipeline oeffnen

**Erwartet (auf `main`):** `build`, `test` und `deploy` sind gruen, `meldung-bei-fehler` wird uebersprungen (skipped).

Zwei Unterschiede zu Jenkins, die oft ueberraschen:

  * `version.txt` aus `build` ist im Job `test` nur da, weil `build` sie als **Artefakt** hochlaedt. Jeder Job laeuft in einem frischen Container.
  * `post { always }` hat kein Gegenstueck fuer die ganze Pipeline. Pro Job gibt es `after_script`.

## Schritt 3: Den Fehlerfall ausprobieren

  * Fuege im Job `test` unter `- cat version.txt` die Zeile `- exit 1` ein und committe auf einem **Feature-Branch** oder auf `main`
  * **Erwartet:** `test` schlaegt fehl, `deploy` laeuft nicht mehr, und `meldung-bei-fehler` laeuft in der Stage `.post` und wird gruen (so getestet)
  * Mach die Aenderung danach rueckgaengig

## Migration in Schritten

  1. **Bestandsaufnahme:** Welche Jobs gibt es (auch aeltere Freestyle-Jobs), welche Plugins, welche Credentials, welche Agents?
  2. **Plugins ersetzen:** Fuer vieles gibt es in GitLab eine eingebaute Funktion (Artefakte, Environments, Merge-Request-Ergebnis). Der Rest wird ein Schritt im `script:`.
  3. **Credentials umziehen:** Als CI/CD-Variablen im Projekt oder in der Gruppe anlegen, Masked und bei Bedarf Protected.
  4. **Gemeinsame Teile auslagern:** Aus einer Jenkins Shared Library werden Templates mit `include` (Block 6).
  5. **Parallelbetrieb:** Die neue Pipeline laeuft neben der alten, bis die Ergebnisse uebereinstimmen. Dann wird Jenkins abgeschaltet.

Tipp: Nicht alles auf einmal. Mit einem kleinen Projekt anfangen und daraus die Vorlage fuer die anderen machen.

## Zusammenfassung

| Jenkins | GitLab CI |
|---------|-----------|
| `agent` | `image:` und `tags:` |
| `stage` mit `steps` | Job mit `script:` in einer Stage |
| `environment` | `variables:` |
| `credentials()` | CI/CD-Variable (Masked) |
| `when { branch }` | `rules: if:` |
| `archiveArtifacts` | `artifacts:` |
| `post` | `after_script:` und Stage `.post` |
| Shared Library | `include:` und Templates |

## Aufraeumen

Nichts zu tun.
