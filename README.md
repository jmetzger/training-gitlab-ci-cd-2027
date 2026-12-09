# Schulung: CI/CD Pipelines und GitLab

## Agenda

Alle Uebungen sind sprachunabhaengig (Shell-Jobs), damit sie fuer Java- und KI-Entwickler gleichermassen passen.
Die Schulung dauert 2 Tage: Kern sind Block 2, 3, 5, 6 und 7. Block 1, 4 und 8 sind vor allem Theorie und Walkthrough.

  1. CI/CD Pipelines und GitLab
     * [CI/CD und der Git Workflow (Theorie mit Grafiken)](01-cicd-grundlagen/01-cicd-und-git-workflow.md)

  1. GitLab CI Grundlagen
     * [Erste Pipeline mit dem Pipeline Editor](02-gitlab-ci-grundlagen/01-erste-pipeline.md)
     * [Rundgang durch die GitLab Plattform](02-gitlab-ci-grundlagen/02-plattform-rundgang.md)

  1. Pipelines in GitLab CI
     * [Stages und Jobs](03-pipelines/01-stages-und-jobs.md)
     * [Variablen](03-pipelines/02-variablen.md)
     * [Rules: Wann laeuft ein Job?](03-pipelines/03-rules.md)
     * [Needs: Jobs ohne Stage-Wartezeit starten](03-pipelines/04-needs.md)
     * [Pipeline Trigger und Parameter](03-pipelines/05-trigger-und-parameter.md)

  1. GitLab Runner
     * Arten und Verwendung von GitLab Runner
     * Installation und Konfiguration
     * Best Practices und Beispiele
     * Praktische Uebung
     * Ordner: `04-gitlab-runner/`
     * Geplante Uebungen: Shared Runner vs. eigener Runner, Runner installieren und registrieren (Bastion-VM, noch zu klaeren), Tags

  1. Caches und Artefakte
     * [Artefakte, Cache und Package Registry](05-caches-artefakte/01-artefakte-cache-registry.md)

  1. GitLab CI Templates
     * [Templates: wiederverwenden und versionieren](06-templates/01-templates.md) (extends, include, Tags, inputs)

  1. GitLab CI und Docker
     * [Docker in der Pipeline: image, Kaniko, services, Container starten/stoppen, Environments](07-gitlab-ci-docker/01-docker-in-der-pipeline.md)
     * [Neue Version per SSH und Docker Compose auf einer VM ausrollen (optional)](07-gitlab-ci-docker/02-deploy-per-ssh.md)
     * Zusatz: [Express.js Image bauen (Kaniko)](07-gitlab-ci-docker/01-image-bauen-und-registry.md)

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
    express/                 Express.js, Jest, ESLint, Dockerfile, Kaniko-Pipeline (fuer Block 7)
  bonus/                     Zusatzuebungen, nicht im Kern (siehe unten)
```

Pro Themenblock: eine Datei pro Uebung, z.B. `03-pipelines/01-stages-und-jobs.md`,
zugehoeriger Code (`.gitlab-ci.yml` usw.) in einem Unterordner `03-pipelines/01-stages-und-jobs/`.

## Testumgebung

* gitlab.com mit dem Standard-Shared-Runner
* Pro Teilnehmer ein eigener gitlab.com-Account (training.tn1 bis ca. training.tn12, Anzahl noch zu klaeren)
* Entwicklung und Tests der Uebungen mit training.tn1
* Eigener Runner ggf. auf einer Bastion-VM (noch zu klaeren)

## Bonus (nicht im Kern, bei Zeit)

* [Unit Tests im Merge Request (JUnit-Report)](bonus/05-unit-tests-im-merge-request.md)
* [FastAPI Image bauen](bonus/07-fastapi-image-bauen.md)
* [Image Scan mit Trivy](bonus/07-image-scan-trivy.md)
