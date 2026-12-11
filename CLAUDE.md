# Schulung GitLab CI/CD

Ziel: Schulungsdokumentation (README.md mit Agenda + Uebungen) fuer ein Training "CI/CD Pipelines und GitLab".
Format/Konventionen: Skill `workshop-training` (Uebungsformat, .yml, keine Umlaute in Dateien, Code-Bloecke ohne Sprach-Annotation, Agenda in README pflegen, TEST-PFLICHT).

## Testumgebung
- gitlab.com mit dem Standard-Shared-Runner von gitlab.com
- Jeder Teilnehmer hat einen eigenen gitlab.com-Account: training.tn1 bis ca. training.tn12 (genaue Namen/Anzahl noch klaeren)
- Eigener Runner (Uebung "GitLab Runner Installation") ggf. auf einer Bastion-VM; noch zu klaeren
- Uebungen muessen auf gitlab.com wirklich durchlaufen (Pipeline gruen), bevor sie als fertig gelten

## Beispiel-Code (vorhandene Repos als Vorlage)
- ../training-build-test-ci-cd-gitlab  (Express.js, Jest, ESLint, Dockerfile, Kaniko)
- ../training-gitlab-cicd-php-with-hello-world  (FastAPI, Dockerfile)
- ../training-microservices-docker-kubernetes/gitlab-ci-cd

## Agenda (Standard-Agenda von IT-Schulungen, der Kunde hat auf dieser Basis gebucht)

Die Punkte sind kein woertlicher Kundenwunsch, sondern der gebuchte Rahmen. Der konkrete Bedarf des Kunden
kann abweichen. Der Trainer geht die Agenda am 1. Tag mit den Teilnehmern durch und entscheidet dann
pro Block, was gebraucht wird und wie tief (Theorie / kurzer Walkthrough / Uebung).

Konsequenz fuers Material: modular vorbereiten, nicht vorab kuerzen.
- Pro Block: Theorie + kurzer Walkthrough als Basis, Uebungen als frei waehlbare Module.
- Teilnehmer sind fast ausschliesslich Entwickler (Java, KI/Python): Uebungen sprachneutral (Shell-Jobs).
- Infrastruktur (z.B. Bastion-VM fuer die Runner-Installation) erst aufsetzen, wenn der Trainer
  das Modul am Tag 1 wirklich waehlt. Bis dahin Runner-Installation als vorbereiteter Demo-Ablauf.

1. CI/CD Pipelines und GitLab
   - Continuous Integration und Delivery
   - Continuous Delivery
   - Der Git Workflow
2. GitLab CI Grundlagen
   - Grundlegendes Konzept (Git Repository, CICD-Pipelines, Runner)
   - Wichtige Komponenten der GitLab Plattform
   - .gitlab-ci.yml file
3. Pipelines in GitLab CI
   - Aufbau / Bestandteile des .gitlab-ci.yml
   - wichtige Schluesselwoerter
   - Pipeline Builds, Steps
   - Pipeline Trigger und Parameter
4. GitLab Runner
   - Arten und Verwendung von GitLab Runner
   - Installation und Konfiguration
   - Best Practices und Beispiele
   - Praktische Uebung
5. Caches und Artefakte
   - Pipeline Caches
   - Artefakt Repository
   - Best Practices und Beispiele
   - Praktische Uebung
6. GitLab CI Templates
   - Pipeline und Job Templates
   - Templates versionieren und testen
   - Best Practices und Beispiele
   - Praktische Uebung
7. GitLab CI und Docker
   - CICD-Jobs im Docker Container
   - GitLab CI Pipelines zum Erstellen von Docker Images
   - GitLab CI zum Starten und Stoppen von Docker Containern
8. GitLab CI und Jenkins
   - Unterschiede zum Jenkins Automation Server
   - GitLab CI und Jenkins Pipelines
   - Migration von Jenkins zu GitLab CI

## Erster Schritt
README.md mit Agenda anlegen, Uebungsordner pro Themenblock (01-..., 02-...) vorschlagen, dann Block fuer Block Inhalte schreiben und auf gitlab.com testen.

## Teststand (intern, nicht in die README)
- Getestet auf gitlab.com (training.tn1): Block 2, 3 (inkl. Pipeline abschalten: skip ci, ci.skip, workflow rules inkl. MR-Falle, CI/CD aus; Testprojekt t-abschalten), 4 (Tags, stuck Job, Kubernetes-Runner per Helm auf DOKS sab-training als tln1), 5, 6, 7 (inkl. Environments und 02-deploy-per-ssh gegen die Bastion-VM, 01-image-bauen-und-registry), 8 (Jenkinsfile-Uebersetzung inkl. Fehlerfall; Perl-Pipeline-Migration inkl. Fehlerfall GIT_COMMIT fehlt, Testprojekt training.tn1/t-perl-migration), Bonus (Unit Tests im MR inkl. Bug und Fix, FastAPI-Image inkl. docker run, Trivy inkl. Fehlerfall CRITICAL, Zertifikat pruefen inkl. Fehlerfall expired.badssl.com und Gegenprobe gitlab.com, Variante auf Kubernetes-Runner gegen internen nginx web.tln1.svc inkl. Gegenprobe Shared Runner; Testprojekt training.tn1/t-zertifikat, TICKET_TOKEN laeuft am 2026-12-20 ab).
- Fehlerfall "Runner nicht zugewiesen" (04/02-kubernetes-runner.md) getestet am 2026-12-11 in training.tn1/t-runner-zuweisen: stuck-Hinweis, Assign to project, neue Pipeline laeuft auf dem Kubernetes-Runner. Der alte Job blieb nach der Zuweisung >3 Min pending. Der Runner #61190560 ist jetzt auch diesem Testprojekt und pipeline-training zugewiesen. Pending-Pipeline 3184961899 dort noch offen (nicht abgebrochen).
- Seite 04/03-job-dauer-und-monitoring.md getestet am 2026-12-11 in training.tn1/t-monitoring: API-Aufrufe (jobs, pipelines, Top 5 per jq, queued_duration waechst bei pending), gitlab-ci-pipelines-exporter 0.6.0 per Docker (Token nur ueber GCPE_GITLAB_TOKEN, ${GITLAB_TOKEN} in config.yml gibt 401), Runner-Metriken auf :9252 (ohne registrierten Runner nur gitlab_runner_concurrent, version_info, worker_slots), promtool check config valid. Nicht getestet: laufender Prometheus/Grafana/Alert, Helm-Wert metrics.enabled, Analyze-Seite (nur nach Doku, versionsabhaengig). Analyze (CI/CD analytics) per Browser-Agent gelesen: Filter Source/Branch/Date range (Last week, 30, 90, 180 Tage), Kennzahlen, Diagramme Duration und Status; keine Job-Auswertung im Free-Tarif; im neuen Projekt 0 Runs am selben Tag (Zeitachse endet am Vortag), mit pipeline-training (13 Runs, 85 % Erfolg) sichtbar. Testpipeline in t-monitoring: Queue-Job nur bei Quelle != push (4 Push-Pipelines gruen, 1 api-Pipeline mit pending Job abgebrochen). Projekt t-monitoring noch vorhanden.
- Seite bonus/12-reports-und-meldungen-im-merge-request.md getestet am 2026-12-11 in training.tn1/t-mr-reports (Free): junit, codequality (Tab Reports im MR), expose_as, metrics (nur "no new changes"), MR-Kommentar per Project Access Token aus dem Job, To-Do "build_failed" mit Auto-merge. Nicht getestet: Pipeline-E-Mails, Slack, Teams, Webhook, Premium/Ultimate-Widgets (nur nach Doku); Schritt 5 im Text nutzt Project Access Token, getestet wurde mit einem Personal Token. Projekt noch vorhanden, MR !1 offen (Auto-merge wieder abgebrochen, Variable MR_TOKEN geloescht).
- Seite 06/02-monatlicher-rebuild.md getestet am 2026-12-11 in training.tn1 (Projekte rebuild-templates, rebuild-all, app-a/b/c): Template mit inputs und Tag v1.0.0, Apps per include, Orchestrator mit parallel:matrix und trigger (project: $CI_PROJECT_NAMESPACE/$APP, strategy: depend), Schedule 0 3 1 * * per Play-Button (REBUILD=true kommt in der App an), Fehlerfall app-b (rot, andere gruen, report mit when: always gruen). Befund: Job-Name `image` ist reserviert (YAML-Fehler), heisst jetzt image-bauen. Nicht getestet: Klick auf New pipeline (Source web; ueber API ist die Quelle api und die Regel greift nicht), Renovate und Group API (nur Ausblick). Schedule danach geloescht, Projekte noch vorhanden.
- Befund Trivy: trivy v0.45.1 gibt es beim Download nicht mehr (404), Seite nutzt jetzt trivy v0.77.0 und crane v0.22.1. Feste Versionen ab und zu anheben.
- Seite bonus/13-ca-chain-pruefen.md getestet am 2026-12-11 in training.tn1/t-ca-chain: Variante A (File-Variable CA_BUNDLE, Let's-Encrypt Root+R11) gruen; Fehlerfaelle nur Intermediate (error 20, rot) und abgelaufenes Zertifikat (rot). Variante B (curl|jq gegen ConfigMap openshift-config/user-ca-bundle, Artefakt, needs) gruen, aber gegen die DOKS-API mit nachgebauter ConfigMap, NICHT gegen echtes OpenShift; falsches Token gibt exit code 22. Temp-Namespace openshift-config im DOKS wieder geloescht, Variablen OC_* im Projekt geloescht. R11 laeuft am 2027-03-12 ab, ab 2027-02-10 wird der Job durch die 30-Tage-Warnung rot (gewollt). Nicht getestet: echtes OpenShift, Variante mit trusted-ca-bundle (100+ Zertifikate).
- Nicht getestet: der Klick auf Merge im MR (Unit-Test-Uebung, Schritt 9).
- Klickwege in der Weboberflaeche teilweise nur nach Doku beschrieben (z.B. Operate > Environments).

## Stand 2026-12-10
- Alle Seiten (Block 1-8 und Bonus) haben eine SVG-Grafik und sind auf gitlab.com getestet. Kurse: 10./11.12. und 17./18.12.2026.
- Offen:
  - DOKS-Cluster `sab-training` (3 Nodes s-4vcpu-8gb, fra1) laeuft seit 2026-12-10 (Kosten); Abbau nur nach Freigabe: `destroy-doks-cluster.sh sab`. Kubeconfig liegt auf client-sab unter /tmp/config, kubectl und helm dort per snap nachinstalliert (Template infra/client-docker.sh ergaenzt).
  - Guacamole-Zugaenge fuer 10./11.12. sind per Mail eingetroffen (2026-12-09), Desktop-Ordner/pCloud dafuer noch nicht angelegt.
  - Bastion-VM `client-sab` laeuft noch (Kosten); Abbau nur nach Freigabe des Trainers (`destroy-client.sh sab`).
  - Klickwege in der Weboberflaeche nur nach Doku (Operate > Environments, Settings > CI/CD > Runners, Variables-Typ File).
