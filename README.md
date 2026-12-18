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
     * [Pipeline abschalten](03-pipelines/06-pipeline-abschalten.md)
     * [YAML: Mehrzeilige Texte mit | und >](03-pipelines/07-yaml-mehrzeilig.md)
     * [Ausgaben aus Skripten im Job-Log sehen](03-pipelines/08-ausgaben-im-job-log.md)
     * [Pipeline Schedules: Pipelines zeitgesteuert starten](03-pipelines/09-schedules.md)
     * [Matrix: Einen Job mit mehreren Werten vervielfachen](03-pipelines/10-matrix.md)

  1. GitLab Runner
     * [Runner, Executors und Tags (stuck Job)](04-gitlab-runner/01-runner-und-tags.md)
     * [Kubernetes-Runner im Cluster installieren](04-gitlab-runner/02-kubernetes-runner.md)
     * [Job-Dauer und Wartezeit: Analyze, API, Exporter und Grafana](04-gitlab-runner/03-job-dauer-und-monitoring.md)
     * [Runner erst spaeter anlegen: Was passiert mit dem wartenden Job?](04-gitlab-runner/04-runner-erst-spaeter-anlegen.md)

  1. Caches und Artefakte
     * [Artefakte, Cache und Package Registry](05-caches-artefakte/01-artefakte-cache-registry.md)
   
  1. Cache und Artefakt-Speicher konfigurieren (Admin)
     * [Artefakt-Backends: Geht auch Artifactory?](05-caches-artefakte/02-artefakt-backends-und-artifactory.md)
     * [Artefakt-Speicher am GitLab-Server (Object Storage)](05-caches-artefakte/04-artefakt-speicher-konfigurieren.md)
     * [Gemeinsamer Cache fuer alle Runner ueber S3](05-caches-artefakte/03-gemeinsamer-cache-s3.md)

  1. GitLab CI Templates
     * [Templates: wiederverwenden und versionieren](06-templates/01-templates.md) (extends, include, Tags, inputs)
     * [Monatlicher Rebuild von vielen Apps (Orchestrator, Template, Trigger)](06-templates/02-monatlicher-rebuild.md)

  1. GitLab CI und Docker
     * [Docker in der Pipeline: image, Kaniko, services, Container starten/stoppen, Environments](07-gitlab-ci-docker/01-docker-in-der-pipeline.md)
     * [Neue Version per SSH und Docker Compose auf einer VM ausrollen (optional)](07-gitlab-ci-docker/02-deploy-per-ssh.md)
     * [Mit Kustomize auf den Kubernetes-Cluster ausrollen (dev und prod)](07-gitlab-ci-docker/03-kustomize-deploy.md)
     * [Image mit Buildah bauen und mit einer Catalog-Component scannen](07-gitlab-ci-docker/04-image-mit-buildah-und-scan.md)
     * Zusatz: [Express.js Image bauen (Kaniko)](07-gitlab-ci-docker/01-image-bauen-und-registry.md)

  1. GitLab CI und Jenkins
     * [Jenkins und GitLab CI: Unterschiede, Jenkinsfile uebersetzen, Migration](08-gitlab-ci-jenkins/01-jenkins-und-gitlab-ci.md)
     * [Uebung: Jenkins-Pipeline mit Perl-Skripten migrieren](08-gitlab-ci-jenkins/02-perl-pipeline-migrieren.md)

  1. Jira
     * [Issues in GitLab und Umstieg von Jira](bonus/15-issues-und-jira-umstieg.md)
     * [Pipeline aus Jira ausloesen (Jira Automation, Trigger-Token)](bonus/16-pipeline-aus-jira-ausloesen.md)
     * [Claude Code per Trigger aufrufen (claude -p in der Pipeline)](bonus/17-claude-code-per-trigger-aufrufen.md)

  1. GitLab Duo (KI-Unterstuetzung)
     * [Foundational Agents und Flows: Ueberblick, wo finden, wie aufrufen](bonus/19-duo-foundational-agents-und-flows.md)
     * [Duo einrichten: Fix CI/CD Pipeline Flow](bonus/10-gitlab-duo-einrichten.md)
     * [Duo aus der Pipeline aufrufen: Jira-Ticket-Text in mehreren Jobs](bonus/18-jira-trigger-mit-gitlab-duo.md)

  1. Praxisprojekt
     * [Komplette Java-Pipeline (Maven): Tests, Security-Scan, Docker-Image, Deployment per SSH](09-praxisprojekt-java/01-java-pipeline-mit-deployment.md)

  1. Bonus (nicht im Kern, bei Zeit)
     * [Unit Tests im Merge Request (JUnit-Report)](bonus/05-unit-tests-im-merge-request.md)
     * [Reports, Links und Meldungen im Merge Request](bonus/12-reports-und-meldungen-im-merge-request.md)
     * [Annotations: Links am Job anzeigen](bonus/20-annotations-links-am-job.md)
     * [Versteckte Features: Was wird wann in der Oberflaeche sichtbar?](bonus/14-versteckte-ui-features.md)
     * [FastAPI Image bauen](bonus/07-fastapi-image-bauen.md)
     * [Image Scan mit Trivy](bonus/07-image-scan-trivy.md)
     * [Zertifikat pruefen, bevor deployt wird](bonus/08-zertifikat-pruefen.md)
     * [Eigene CA fuer Node.js (Pod zu Pod), Zertifikat vor dem Rollout pruefen](bonus/09-ca-zertifikat-nodejs-pod-zu-pod.md)
     * [CA-Zertifikate und Chain pruefen (auch aus OpenShift)](bonus/13-ca-chain-pruefen.md)
     * [SVN mit GitLab CI/CD integrieren](bonus/11-svn-mit-gitlab-ci-integrieren.md)

  1. Documentation
     * [Gitlab CI/CD Predefined Variables](https://docs.gitlab.com/ci/variables/predefined_variables/)
