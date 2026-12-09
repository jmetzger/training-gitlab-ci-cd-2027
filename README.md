# Schulung: CI/CD Pipelines und GitLab

## Agenda

Status: Entwurf. Vorhandene Uebungen und Beispielcode aus den Repos training-build-test-ci-cd-gitlab,
training-gitlab-cicd-php-with-hello-world, containerisierung-docker-kubernetes und training-kubernetes-security
wurden uebernommen, sind aber noch nicht auf gitlab.com getestet.
Hinweis: Block 2 und 3 sind getestet: Die Pipelines liefen auf gitlab.com (Konto training.tn1) mit dem
erwarteten Ergebnis, Trigger, Schedule und Variablen wurden per API geprueft. Die Klickwege in der
Weboberflaeche (Menuenamen) sind nach der Dokumentation beschrieben, aber noch nicht im Browser nachgeklickt.
Alle Uebungen sind sprachunabhaengig (Shell-Jobs), damit sie fuer Java- und KI-Entwickler gleichermassen passen.
Die Beispielanwendungen unter beispiel-app/ sind optionale Zusaetze fuer die Bloecke 5 bis 7.

  1. CI/CD Pipelines und GitLab
     * Continuous Integration und Delivery
     * Continuous Delivery
     * Der Git Workflow
     * Ordner: `01-cicd-grundlagen/`

  1. GitLab CI Grundlagen
     * Grundlegendes Konzept (Git Repository, CICD-Pipelines, Runner)
     * Wichtige Komponenten der GitLab Plattform
     * .gitlab-ci.yml file
     * Ordner: `02-gitlab-ci-grundlagen/`
     * [Erste Pipeline mit dem Pipeline Editor](02-gitlab-ci-grundlagen/01-erste-pipeline.md)
     * [Rundgang durch die GitLab Plattform](02-gitlab-ci-grundlagen/02-plattform-rundgang.md)

  1. Pipelines in GitLab CI
     * Aufbau / Bestandteile des .gitlab-ci.yml
     * Wichtige Schluesselwoerter (stages, script, rules, variables, needs, ...)
     * Pipeline Builds, Steps
     * Pipeline Trigger und Parameter
     * Ordner: `03-pipelines/`
     * [Stages und Jobs](03-pipelines/01-stages-und-jobs.md)
     * [Variablen](03-pipelines/02-variablen.md)
     * [Rules: Wann laeuft ein Job?](03-pipelines/03-rules.md)
     * [Needs: Jobs ohne Stage-Wartezeit starten](03-pipelines/04-needs.md)
     * [Pipeline Trigger und Parameter](03-pipelines/05-trigger-und-parameter.md)
     * Geplant: Pipeline-Inputs (spec:inputs)

  1. GitLab Runner
     * Arten und Verwendung von GitLab Runner
     * Installation und Konfiguration
     * Best Practices und Beispiele
     * Praktische Uebung
     * Ordner: `04-gitlab-runner/`
     * Geplante Uebungen: Shared Runner vs. eigener Runner, Runner installieren und registrieren (Bastion-VM, noch zu klaeren), Tags

  1. Caches und Artefakte
     * Pipeline Caches
     * Artefakt Repository
     * Best Practices und Beispiele
     * Praktische Uebung
     * Ordner: `05-caches-artefakte/`
     * [Unit Tests im Merge Request (JUnit-Report als Artefakt)](05-caches-artefakte/01-unit-tests-im-merge-request.md) (uebernommen, noch ungetestet)
     * Geplant: npm-Cache (Express.js), Artefakte zwischen Jobs, expire_in, Package Registry

  1. GitLab CI Templates
     * Pipeline und Job Templates
     * Templates versionieren und testen
     * Best Practices und Beispiele
     * Praktische Uebung
     * Ordner: `06-templates/`
     * Geplante Uebungen: extends/Hidden Jobs, include (local/project/remote), Template-Projekt mit Tags/Versionen, CI/CD Components

  1. GitLab CI und Docker
     * CICD-Jobs im Docker Container
     * GitLab CI Pipelines zum Erstellen von Docker Images
     * GitLab CI zum Starten und Stoppen von Docker Containern
     * Ordner: `07-gitlab-ci-docker/`
     * [Docker Image bauen und in Registry pushen (Express.js, Kaniko)](07-gitlab-ci-docker/01-image-bauen-und-registry.md) (uebernommen, noch ungetestet)
     * [FastAPI Image bauen](07-gitlab-ci-docker/02-fastapi-image-bauen.md) (uebernommen, noch ungetestet)
     * [Image Scan mit Trivy](07-gitlab-ci-docker/03-image-scan-trivy.md) (uebernommen, noch ungetestet)
     * Geplant: image/services, Container starten/stoppen

  1. GitLab CI und Jenkins
     * Unterschiede zum Jenkins Automation Server
     * GitLab CI und Jenkins Pipelines
     * Migration von Jenkins zu GitLab CI
     * Ordner: `08-gitlab-ci-jenkins/`
     * Geplante Uebungen: Jenkinsfile in .gitlab-ci.yml uebersetzen

## Ordnerstruktur (Vorschlag)

```
training-gitlab-cicd/
  README.md                  Agenda + Links auf Uebungen
  CLAUDE.md
  01-cicd-grundlagen/
  02-gitlab-ci-grundlagen/
  03-pipelines/
  04-gitlab-runner/
  05-caches-artefakte/
  06-templates/
  07-gitlab-ci-docker/
  08-gitlab-ci-jenkins/
  beispiel-app/
    express/                 Express.js, Jest, ESLint, Dockerfile, Kaniko-Pipeline
    fastapi/                 FastAPI, Dockerfile, Kaniko-Pipeline
```

Pro Themenblock: eine Datei pro Uebung, z.B. `03-pipelines/01-stages-und-jobs.md`,
zugehoeriger Code (`.gitlab-ci.yml` usw.) in einem Unterordner `03-pipelines/01-stages-und-jobs/`.

## Testumgebung

* gitlab.com mit dem Standard-Shared-Runner
* Pro Teilnehmer ein eigener gitlab.com-Account (training.tn1 bis ca. training.tn12, Anzahl noch zu klaeren)
* Entwicklung und Tests der Uebungen mit training.tn1
* Eigener Runner ggf. auf einer Bastion-VM (noch zu klaeren)
