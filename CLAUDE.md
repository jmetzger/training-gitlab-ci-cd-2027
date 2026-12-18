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
- Die Accounts training.tn1 bis tn12 wurden nach den Tests geleert (2026-12-14, siehe Abschnitt "Trainings-Accounts leeren"): die unten genannten Testprojekte, Variablen und Pipelines gibt es nicht mehr. Die Testergebnisse gelten fuer den damaligen Stand.
- Getestet auf gitlab.com (training.tn1): Block 2, 3 (inkl. Pipeline abschalten: skip ci, ci.skip, workflow rules inkl. MR-Falle, CI/CD aus; Testprojekt t-abschalten), 4 (Tags, stuck Job, Kubernetes-Runner per Helm auf DOKS sab-training als tln1), 5, 6, 7 (inkl. Environments und 02-deploy-per-ssh gegen die Bastion-VM, 01-image-bauen-und-registry), 8 (Jenkinsfile-Uebersetzung inkl. Fehlerfall; Perl-Pipeline-Migration inkl. Fehlerfall GIT_COMMIT fehlt, Testprojekt training.tn1/t-perl-migration), Bonus (Unit Tests im MR inkl. Bug und Fix, FastAPI-Image inkl. docker run, Trivy inkl. Fehlerfall CRITICAL, Zertifikat pruefen inkl. Fehlerfall expired.badssl.com und Gegenprobe gitlab.com, Variante auf Kubernetes-Runner gegen internen nginx web.tln1.svc inkl. Gegenprobe Shared Runner; Testprojekt training.tn1/t-zertifikat).
- Fehlerfall "Runner nicht zugewiesen" (04/02-kubernetes-runner.md) getestet am 2026-12-11 in training.tn1/t-runner-zuweisen: stuck-Hinweis, Assign to project, neue Pipeline laeuft auf dem Kubernetes-Runner. Der alte Job blieb nach der Zuweisung >3 Min pending.
- Seite 04/03-job-dauer-und-monitoring.md getestet am 2026-12-11 in training.tn1/t-monitoring: API-Aufrufe (jobs, pipelines, Top 5 per jq, queued_duration waechst bei pending), gitlab-ci-pipelines-exporter 0.6.0 per Docker (Token nur ueber GCPE_GITLAB_TOKEN, ${GITLAB_TOKEN} in config.yml gibt 401), Runner-Metriken auf :9252 (ohne registrierten Runner nur gitlab_runner_concurrent, version_info, worker_slots), promtool check config valid. Nicht getestet: laufender Prometheus/Grafana/Alert, Helm-Wert metrics.enabled. Analyze (CI/CD analytics) per Browser-Agent gelesen: Filter Source/Branch/Date range (Last week, 30, 90, 180 Tage), Kennzahlen, Diagramme Duration und Status; keine Job-Auswertung im Free-Tarif; im neuen Projekt 0 Runs am selben Tag (Zeitachse endet am Vortag), mit pipeline-training (13 Runs, 85 % Erfolg) sichtbar. Testpipeline in t-monitoring: Queue-Job nur bei Quelle != push (4 Push-Pipelines gruen, 1 api-Pipeline mit pending Job abgebrochen).
- Seite bonus/12-reports-und-meldungen-im-merge-request.md getestet am 2026-12-11 in training.tn1/t-mr-reports (Free): junit, codequality (Tab Reports im MR), expose_as, metrics (nur "no new changes"), MR-Kommentar per Project Access Token aus dem Job, To-Do "build_failed" mit Auto-merge. Nicht getestet: Pipeline-E-Mails, Slack, Teams, Webhook, Premium/Ultimate-Widgets (nur nach Doku); Schritt 5 im Text nutzt Project Access Token, getestet wurde mit einem Personal Token.
- Seite 06/02-monatlicher-rebuild.md getestet am 2026-12-11 in training.tn1 (Projekte rebuild-templates, rebuild-all, app-a/b/c): Template mit inputs und Tag v1.0.0, Apps per include, Orchestrator mit parallel:matrix und trigger (project: $CI_PROJECT_NAMESPACE/$APP, strategy: depend), Schedule 0 3 1 * * per Play-Button (REBUILD=true kommt in der App an), Fehlerfall app-b (rot, andere gruen, report mit when: always gruen). Befund: Job-Name `image` ist reserviert (YAML-Fehler), heisst jetzt image-bauen. Nicht getestet: Klick auf New pipeline (Source web; ueber API ist die Quelle api und die Regel greift nicht), Renovate und Group API (nur Ausblick). Schedule danach geloescht.
- Befund Trivy: trivy v0.45.1 gibt es beim Download nicht mehr (404), Seite nutzt jetzt trivy v0.77.0 und crane v0.22.1. Feste Versionen ab und zu anheben.
- Seite bonus/13-ca-chain-pruefen.md getestet am 2026-12-11 in training.tn1/t-ca-chain: Variante A (File-Variable CA_BUNDLE, Let's-Encrypt Root+R11) gruen; Fehlerfaelle nur Intermediate (error 20, rot) und abgelaufenes Zertifikat (rot). Variante B (curl|jq gegen ConfigMap openshift-config/user-ca-bundle, Artefakt, needs) gruen, aber gegen die DOKS-API mit nachgebauter ConfigMap, NICHT gegen echtes OpenShift; falsches Token gibt exit code 22. Temp-Namespace openshift-config im DOKS wieder geloescht, Variablen OC_* im Projekt geloescht. R11 laeuft am 2027-03-12 ab, ab 2027-02-10 wird der Job durch die 30-Tage-Warnung rot (gewollt). Nicht getestet: echtes OpenShift, Variante mit trusted-ca-bundle (100+ Zertifikate).
- Seite bonus/09-ca-zertifikat-nodejs-pod-zu-pod.md (Commit 3a6680e) getestet am 2026-12-11: Teil A auf DOKS sab-training (Client ohne CA: UNABLE_TO_VERIFY_LEAF_SIGNATURE, mit NODE_EXTRA_CA_CERTS OK, fehlende ConfigMap: ContainerCreating/FailedMount und Start nach Nachziehen; Namespace wieder geloescht). Lokal: Node 20 ignoriert SSL_CERT_FILE, falscher Hostname gibt ERR_TLS_CERT_ALTNAME_INVALID, openssl-Pruefungen einzeln (`-checkhost` liefert auch bei Nichtpassen Exit 0). Nicht getestet: Pipeline in Teil B auf gitlab.com, OpenShift.
- Seite bonus/10-gitlab-duo-einrichten.md (GitLab Duo, Flow "Fix CI/CD Pipeline"), Stand 2026-12-11: vom Trainer in der Trial-Gruppe gitlab.com/blaumann1 ausprobiert, nicht von Claude nachgetestet. Berichtet: Button "Fix pipeline with Duo" war nutzbar, bei MR-Titel mit `Draft:` lief der Flow nicht an (nur das Panel oeffnete sich), ohne `Draft:` funktionierte es. Nicht bestaetigt: Inhalt des erzeugten MR, gruene Pipeline nach dem Merge (steht so in Schritt 4), Aufraeumen. Screenshot der Flow-Einstellung stammt vom Trainer, die zwei SVG-Grafiken sind nur lokal gerendert geprueft. Duo wird nicht aus der .gitlab-ci.yml aufgerufen (dazu nichts in der Doku gefunden, nur Websuche).
- Seite 07/03-kustomize-deploy.md (Commit 689c1d3), Stand 2026-12-11: auf DOKS sab-training von der Bastion als root (Kubeconfig /tmp/config) getestet, in temporaeren Namespaces (wieder geloescht): dev und prod ausgerollt, nginx antwortet, zwei Namespaces parallel ohne Kollision; Pod mit alpine/k8s:1.35.10 als ServiceAccount default ohne RoleBinding `no`, mit `edit` `yes` und Rollout inkl. neuem ConfigMap-Hash. Nicht getestet: Pipeline auf gitlab.com mit echtem Job (auch ob Job-Pods als default laufen), Klick auf deploy-prod, beide Fehlerfaelle, Schritt 2 als tlnN mit kopierter Kubeconfig. Die Uebung gilt damit noch nicht als fertig.
- Seite 03/07-yaml-mehrzeilig.md, Stand 2026-12-11: YAML-Ergebnisse lokal mit Parser geprueft, SVG lokal gerendert. Nicht auf gitlab.com getestet (auch die Aussage zum Exit-Code im `|`-Block).
- Nicht getestet: der Klick auf Merge im MR (Unit-Test-Uebung, Schritt 9).
- Klickwege in der Weboberflaeche teilweise nur nach Doku beschrieben (z.B. Operate > Environments).

## Stand 2026-12-14
- Kurse: 10./11.12. und 17./18.12.2026. Die Seiten haben eine SVG-Grafik (Ausnahme: bonus/11); was auf gitlab.com getestet ist, steht oben im Teststand (nicht jede spaeter ergaenzte Seite ist dort erfasst).
- Infrastruktur: DOKS `sab-training` (3 Nodes), Bastion `client-sab` und DNS-Eintrag `client-sab.do.t3isp.de` am 2026-12-11 auf Entscheidung des Trainers mit den Skripten aus `training-client-doks-cluster` geloescht. Am 2026-12-14 lesend geprueft: `doctl` (Team T3 Company) listet nichts davon, in der Zone do.t3isp.de gibt es keinen Eintrag mit "sab". Die dort laufenden `client-db` und `db-training` gehoeren nicht zu dieser Schulung.
- GitLab: am 2026-12-11 wurden fuer training.tn1 auf Entscheidung des Trainers alle Projekte, auch die aus frueheren Kursen, und die Gruppen `bb-testgruppe1`, `blaumann` und `jochenblaumann` zum Loeschen vorgemerkt (`deletion_scheduled`, bis zum Ablauf der Wartefrist wiederherstellbar). Am 2026-12-14 wurden die vorgemerkten Projekte endgueltig geloescht; die 9 Projekte in den vorgemerkten Gruppen verschwinden mit der Gruppe. Ob in `bb-testgruppe1` Projekte anderer Mitglieder lagen, wurde vorher nicht geprueft.
- Offen: Runner `k8s-tln1` (#61190560) liess sich am 2026-12-11 nicht loeschen (mehreren Projekten zugewiesen); am 2026-12-14 antwortet die API mit "403 No access granted", ob er noch existiert ist unklar.
- Fuer 17./18.12. vorher noetig, falls die Module gewaehlt werden: Bastion (Runner-Installation, Deploy per SSH) und DOKS-Cluster (Kubernetes-Runner) neu aufsetzen (Skill `training-client-doks-cluster`; infra/client-docker.sh installiert auch kubectl und helm), Projekte in den geleerten Accounts neu anlegen.
- Offen aus den Teilnehmerfragen (FragenTodo.txt in pCloud, Ordner 2026-12-10):
  - Scraper (Frage 5, Eric): nur Vermutungen, die genaue Fehlermeldung fehlt.
  - Release-Workflow (Frage 7, David): nicht bearbeitet.
  - Pipeline abschalten (Frage 8, Eric): offen, ob pro Branch, pro Commit oder fuers ganze Projekt gemeint ist; Seite 03/06 deckt die Varianten ab.
  - GitLab Duo: Seite bonus/10 beschreibt das Einrichten (Teststand oben; offen: MR-Inhalt und Pipeline nach Merge pruefen, Beispiel im Text `ech "hallo"`, in der Grafik `ech "hello"`; ein Trial ist befristet, fuer die Teilnehmer-Accounts hoechstens als Trainer-Demo). Tarife/Credits nur muendlich aus einer Websuche, nicht in der Seite und nicht verifiziert (Quellen widersprechen sich bei Credit-Mengen und Trial-Dauer): vor Weitergabe auf about.gitlab.com/pricing pruefen.
- Offen an den Seiten:
  - 03/06-pipeline-abschalten: 19.7-Release-Datum 17.12.2026 ist nur abgeleitet (dritter Donnerstag), am 17.12. pruefen. Policies, Server Hook nur nach Doku/Quellcode.
  - 04/02-kubernetes-runner: `kubectl logs deploy/gitlab-runner` in Schritt 5 und im Fehlerfall nicht als Uebungsschritt getestet; OpenShift nicht getestet. Im Fehlerfall sind "Lock to current projects" (nur aus Kenntnis der Funktion) und der Menueweg **Build > Pipelines > New pipeline** nicht selbst geprueft. Das Zuweisen und die stuck-Meldung sind getestet (Teststand).
  - 04/03-job-dauer-und-monitoring (angelegt 2026-12-11 auf Wunsch des Trainers, Commits 718098a und f70044d; Analyze als erster Schritt, fuenf SVG-Grafiken, in der README unter Block 4): Schritt 1 setzt ein Projekt mit Pipelines vom Vortag oder aelter voraus, nach dem Leeren der Accounts also erst am 2. Kurstag (18.12.) mit dem neu angelegten `pipeline-training` sinnvoll. Dass Pipelines erst am Folgetag in Analyze erscheinen, ist nur aus der Zeitachse abgeleitet. Nicht getestet: Klick auf New pipeline fuer den Queue-Job (nur per API gestartet), die Aussage zu fertigen Grafana-Dashboards in der Dashboard-Suche (nicht nachgesehen). Die Grafiken zu Analyze und Grafana sind schematisch.
  - 04 `concurrent` (Seiten 01 und 02, Commit eedac5d): nicht getestet. Moeglicher Test: parallele Jobs mit `concurrent = 1` gegen 3 auf dem eigenen Runner.
  - bonus/08-zertifikat-pruefen: Aufraeum-Befehl fuer den nginx nicht getestet. Der Check prueft nur das Ablaufdatum, nicht den Hostnamen (lokal: wrong.host.badssl.com laeuft durch). Ob ein Zusatz mit `-verify_hostname` rein soll, ist offen; das Verhalten von `-verify_return_error` in der Pipe ist nicht abschliessend geklaert.
  - Nachfragen des Trainers am 2026-12-11 (nur beantwortet, keine Seite geaendert): bonus/08 ist weiter in der README verlinkt; `when: on_failure` (Unterstrich) ist nach Kenntnisstand nicht veraltet, als veraltet gilt `only`/`except` (nicht gegen die aktuelle Doku geprueft). Dazu PKI (Public Key Infrastructure) und woher man ein neues CA-Bundle bekommt (Seite der CA, System-Bundle, Export im Browser, `openssl s_client -showcerts`); die Browser-Klickwege sind nicht getestet. Offen, ob bonus/13 dazu einen Abschnitt bekommen soll.
  - bonus/09 Teil B hat beim Gegenlesen am 2026-12-14 zwei Luecken (noch nicht behoben): `$NAMESPACE` ist nirgends definiert, und die Pipeline legt die ConfigMap `node-code` nicht an, die backend.yml einbindet (frischer Namespace: Pod bliebe in ContainerCreating). Ausserdem ist offen, ob das Image `bitnami/kubectl:latest` noch so verfuegbar ist. Vor Nutzung auf gitlab.com testen.
  - bonus/13-ca-chain-pruefen (angelegt 2026-12-11 auf Wunsch des Trainers mit der `jq`-Variante, Commit 689c1d3): "OCP" wurde als OpenShift verstanden, nicht bestaetigt. Offen: Variante B an echtem OpenShift pruefen; die Seite beschreibt nicht, wie ServiceAccount, Rolle und Token `OC_TOKEN` angelegt werden; `user-ca-bundle` gibt es vermutlich nur bei hinterlegter eigener CA (nicht geprueft). Nicht getestet: Schedule (Schritt 7), `-partial_chain`, `keytool`, die ConfigMap-Alternativen (`kube-root-ca.crt` braucht auch anderen Pfad und Key), Fall `jq` liefert `null`. SVG nur als XML geprueft, nicht angesehen.
  - Kundenfall Zertifikatspruefung (Frage aus dem Kurs 2026-12-11): Zertifikat kommt von einem Dienstleister des Kunden. Offen: Format (PEM/PFX), wer den Key erzeugt, wo die Dateien vor dem Rollout liegen, Ziel oeffentlich oder nur intern.
  - 08/02-perl-pipeline-migrieren: Tab Tests nur per API bestaetigt, nicht in der Weboberflaeche angeklickt. Echte Perl-Tests mit `prove` und TAP::Formatter::JUnit stehen nicht auf der Seite und sind nicht getestet (moeglicher Zusatz).
  - bonus/11-svn-mit-gitlab-ci-integrieren (angelegt 2026-12-11 auf Nachfrage des Trainers, Commit a9cf0b8, in der README unter Bonus; empfohlen wird die Migration nach Git, SVN behalten und git-svn nur als Uebergang): nichts davon getestet (Hook, Pipeline, git-svn-Befehle), keine SVG-Grafik. Beim Gegenlesen aufgefallen, nicht behoben: der im Text genannte `HEAD`-Fallback fehlt in der .gitlab-ci.yml (leeres `SVN_REV` bei manuellem Start); SVN-Hooks laufen mit leerer Umgebung, `TRIGGER_TOKEN` muss also im Hook gesetzt oder eingelesen werden (Text nennt auch die Server-Umgebung); SVN-Tags werden durch `git svn clone` nicht zu echten Git-Tags. Offen ausserdem, ob die Varianten in Lesereihenfolge 1, 2, 3 umnummeriert werden (jetzt 3, 1, 2).
  - 07/03-kustomize-deploy: Pipeline auf gitlab.com testen (braucht neuen DOKS-Cluster und Runner), dabei `kubectl auth whoami` im Job pruefen. Offen, ob es bei `edit` fuer den ServiceAccount default bleibt (erlaubt auch Secrets lesen, z. B. runner-token) oder ein Bonus-Abschnitt mit ServiceAccount `deployer` dazukommt: Rolle nur fuer deployments, services, configmaps hat am 2026-12-11 im Cluster fuer apply -k und rollout status gereicht (secrets/pods: Forbidden); Helm-Wert `runners.serviceAccountName` nicht getestet. In den Voraussetzungen fehlen der cp-Befehl fuer die Kubeconfig (steht in 04/02) und der Hinweis auf die Admin-Rechte; der Satz, dass in GitLab keine Kubeconfig einzutragen ist, steht nur knapp in Schritt 3.
  - CA-Zertifikate im Pod testen (Frage des Trainers 2026-12-11): bonus/09 (eigene CA, Node.js) und bonus/13 (Kette pruefen, Hinweis mit `kubectl exec` auf das System-Bundle) decken es teilweise ab. Eine Uebung mit update-ca-certificates und Test im laufenden Pod per openssl/curl `--cacert` gibt es nicht; der `kubectl exec`-Hinweis in bonus/13 ist laut Teststand nicht als getestet erfasst.
  - 06/02-monatlicher-rebuild (angelegt 2026-12-11 auf Wunsch des Trainers, Commit b9aa0ff, in der README unter Block 6, in der README.pdf): ausgehend von der Frage "30 Java-Apps alle 30 Tage neu bauen und deployen"; Empfehlung ein Repo pro App plus Template und Orchestrator, Monorepo nur bei einem Team und eng gekoppelten Apps. Build und Deploy sind Attrappen (echo, kein Maven, kein Image). Offen: Klick auf New pipeline (Schritt 4 und 6) nicht getestet; Renovate, Group API und Teamgruppen nur als Ausblick; SVG nur als XML geprueft, nicht angesehen. Fuer eine Vorfuehrung alle fuenf Projekte neu anlegen (Vorlagen in 06-templates/02-monatlicher-rebuild/, `<DEIN-BENUTZERNAME>` ersetzen, Tag v1.0.0 setzen).
  - bonus/12-reports-und-meldungen-im-merge-request (angelegt 2026-12-11 auf Frage des Trainers, Commit 689c1d3, in der README unter Bonus): Die Seite weicht in einem Punkt vom Test ab, noch nicht behoben. Getestet wurde der Code-Quality-Report mit `"fingerprint": "demo-$DEMO_FEHLER"` (MR zeigte "1 new finding and 1 fixed finding"), auf der Seite steht der feste Wert `demo-regel-readme-1`. Damit haben main und Feature-Branch dasselbe Finding, der MR duerfte kein neues Finding melden, und Schritt 4 (Zeile "Code Quality scans found 1 ...", Punkt 2) stimmt dann nicht. Vor Nutzung Fingerprint oder Text anpassen und im MR pruefen. Ebenfalls nicht getestet: Kommentar mit Project Access Token (getestet mit Personal Token), Beschriftung des Buttons "Set to auto-merge", SVG nur als XML geprueft, Bild-Links zur GitLab-Doku nicht einzeln aufgerufen. Dass es ohne Auto-merge keinen To-Do-Eintrag gibt, ist nur an einem Lauf beobachtet.
  - "Werden manuelle Aktionen geloggt?" (Frage des Trainers 2026-12-11, nur im Chat beantwortet, keine Seite): Kurzantwort aus Kenntnisstand, weder getestet noch in der Doku nachgeschlagen. Am manuellen Job ("Started by", API-Feld `user`), an der Pipeline (ausloesender User) und in der Deployment-Liste des Environments ist der User sichtbar; zentrale Audit Events nur in Premium/Ultimate. Vor Weitergabe an Teilnehmer pruefen (auch Retry/Cancel und Schedule per Play). Offen, ob daraus eine Seite werden soll.
  - Token GITLAB_TOKEN_TN1 (Umgebung des Trainer-Rechners) in GitLab widerrufen bzw. erneuern; Ablaufdatum und Gueltigkeit nach dem Leeren der Accounts nicht geprueft.
  - Klickwege in der Weboberflaeche nur nach Doku (Operate > Environments, Settings > CI/CD > Runners, Variables-Typ File).
- Lokal auf dem Trainer-Rechner liegt seit 2026-12-11 ein API-Token fuer training.tn1 in ~/.cache/claude-tok/gl (nicht im Repo, Ablauf 2026-12-19; ob er nach dem Leeren der Accounts noch gilt, ist nicht geprueft). Kann geloescht bzw. in GitLab widerrufen werden.
- Guacamole-Zugaenge fuer 10./11.12. sind per Mail eingetroffen (2026-12-09); ob Desktop-Ordner/pCloud dafuer angelegt wurden, ist nicht festgehalten.

## Trainings-Accounts leeren, Stand 2026-12-14
- Skill `training-gitlab-accounts-reset` (Repo `blaumann-intern/claude-skills`) leert die Inhalte von training.tn1 bis tn12. Die Accounts selbst und SSH-Keys bleiben. Ohne `--apply` wird nur angezeigt; geloescht wird erst nach Freigabe des Trainers.
- Ein Token pro Account (ein gemeinsamer Token ist fuer persoenliche Projekte nicht moeglich), SOPS-verschluesselt im Repo `auth-credentials` unter `gitlab-training-tn<N>/`; wie sie geladen werden, steht in der SKILL.md.
- Am 2026-12-14 ausgefuehrt und per Dry-Run nachgeprueft: alle 12 Accounts haben 0 eigene Projekte und 0 aktive Gruppen. SSH-Keys: je 1 bei tn1 und tn8.
- Zum Loeschen vorgemerkte Top-Level-Gruppen (u.a. `bb-testgruppe1`, `training.tln2`) lassen sich nicht sofort entfernen; gitlab.com loescht sie nach Ablauf der Frist selbst. Die Dauer der Frist ist nicht geprueft.
- Auf Wunsch des Trainers wurden die GitLab-Benachrichtigungen und alle Mails an die training.tn-Adressen im Outlook-Postfach in "Geloeschte Elemente" verschoben (nichts endgueltig geloescht).

## PDF (README.pdf), Stand 2026-12-14
- Anlass am 2026-12-11: die SVG-Grafiken fehlten im PDF. Ursache: die Action haengt alle Unterseiten in eine Datei im Repo-Root, die relativen Bildpfade (`bilder/x.svg`) liefen ins Leere. Behoben im Repo `jmetzger/github-md2pdf` (auf Entscheidung des Trainers), gilt damit fuer alle Repos, die diese Action nutzen.
- Stand dort (master, Commit 0d924c9, am 2026-12-14 geprueft): `pdf-deployment.yml` nutzt fest `dockertrainereu/github-md2pdf:2.0.0` (Docker Hub, nicht GitHub Registry). Node 22, Puppeteer 26.1.0, md-to-pdf 5.2.5, `package-lock.json` mit `npm ci`.
- Neu in 2.0.0: Fusszeile ab Seite 2, links "Seite X von N", rechts "powered by Jochen \"im Blaumann\"(TM)", Seite 1 ohne beides (in `app.js` per pdf-lib gestempelt).
- Neue Image-Version: Git-Tag `vX.Y.Z` pushen (baut das Image), danach die Version in `pdf-deployment.yml` anheben. Zurueck geht es mit `1.2.1` (altes Chromium, ohne Fusszeile).
- PDF neu erzeugen: `gh workflow run pdf-deployment.yml --repo jmetzger/github-md2pdf --field repository=training-gitlab-ci-cd-2027` (Repo-Name auf GitHub, nicht der lokale Ordnername). Die Action nimmt nur, was gepusht ist, und committet `README.pdf` selbst.
- README.pdf zuletzt am 2026-12-18 mit 2.0.0 erzeugt (zweiter Lauf nach dem Commit der Buildah-Seite, Commit 90d6c5e, Workflow gruen; davor 655a3fc, 3,3 MB; Seitenzahl und Inhalt nicht geprueft; der Stand davor: 2026-12-11, Commit 3d767c9, 118 Seiten); Grafiken, Umbruch und Fusszeile hat der Trainer vorab an einem Vergleichs-PDF im Browser abgenommen. Nicht jede der 118 Seiten ist einzeln geprueft.
- Offen:
  - Dependabot in `github-md2pdf`: 1 offener Alert (`glob`, moderate).
  - Markenzeichen in der Fusszeile ist (TM). Der Trainer fragte nach dem "deutschen Markennamen-Symbol"; das Zeichen (R) nur, wenn die Marke eingetragen ist (nicht geklaert). Der Trainer hat die Version mit (TM) abgenommen.
  - Der Skill `workshop-training` nennt die feste Image-Version und die Fusszeile noch nicht.

## Seite 05/02-artefakt-backends-und-artifactory.md, Stand 2026-12-17
- Nicht getestet: beide Upload-Pipelines (keine Artifactory-Instanz, nur YAML lokal geparst), gitlab.rb-Beispiel. Dass Artifactory kein Backend ist, stuetzt sich auf die unterstuetzten Provider in der GitLab-Doku (per Websuche), nicht auf einen Versuch.

## Seite 05/03-gemeinsamer-cache-s3.md, Stand 2026-12-17
- Nicht getestet: weder auf einem Runner noch gegen S3/MinIO (nur YAML lokal geparst, config.toml-Parameter mit der Runner-Doku abgeglichen). Log-Meldungen und Fehlertabelle aus Kenntnisstand. Gilt noch nicht als fertig.

## Seite 05/04-artefakt-speicher-konfigurieren.md, Stand 2026-12-17
- Nicht getestet: kein eigenes GitLab (Linux-Paket/Helm) vorhanden. Befehle und Schluessel mit der GitLab-Doku abgeglichen. Das gitlab.rb-Beispiel aus 05/02 ist hierher umgezogen.

## Vorbereitung Kurs 17./18.12., Stand 2026-12-16
- Bastion `client-sab` neu angelegt (infra/client-docker.sh, IP 201.79.13.78, `client-sab.do.t3isp.de`); geprueft: cloud-init fertig, Docker, kubectl, helm, tln1/tln12, DNS. Kein DOKS-Cluster (Entscheidung des Trainers), Kubernetes-Runner also erst nach Neuaufbau. Nach dem Kurs abbauen: `destroy-client.sh sab`.
- Yopad https://yopad.eu/p/gitlab-ci-cd neu befuellt; alter Stand als yopad-gitlab-ci-cd-2026-12-10_11.txt im pCloud-Ordner des ersten Kurses.
- Praesentation in Drive: "2026-12-17 GitLab CI/CD - Präsentation" (Kopie der IT-Schulungen-Vorlage, Folien 1 und 2 angepasst).
- Desktop-Verknuepfung auf den pCloud-Ordner angelegt, Script fuer den zweiten Rechner per Mail an den Trainer geschickt.

## Seite 03/09-schedules.md, Stand 2026-12-18
- Angelegt 2026-12-17 auf Wunsch des Trainers (Commit 02b8789, in der README unter Block 3, SVG bilder/16). Per API getestet in training.tn1/t-schedule (Projekt danach zum Loeschen vorgemerkt): Regeln je Variable `AUFGABE`, CI_PIPELINE_SCHEDULE_DESCRIPTION im Job, Tippfehler in der Variable ergibt keine Pipeline (kein Fehler), bei `no_one_allowed` 403 beim Anlegen/Aendern von Schedule-Variablen (vorhandene liefen weiter), `*/5` ergibt next_run_at erst zur vollen Stunde (Free).
- Befund, offen: ein per API neu angelegtes Projekt hatte `ci_pipeline_variables_minimum_override_role` = `developer`. Das widerspricht der Aussage in 03/05 ("Neue Projekte erlauben es nicht", am 10./11.12. beobachtet). Ursache unklar (GitLab-Default, Gruppe/Namespace oder API gegen Oberflaeche). Bei Gelegenheit ein Projekt ueber die Weboberflaeche anlegen und den Wert unter Settings > CI/CD > Variables ablesen, dann 03/05 und 03/09 ("Schritt 1") entsprechend umformulieren. Chrome-Verbindung war am 2026-12-18 nicht verfuegbar (auch der Browser-Subagent fand keine mcp__claude-in-chrome-Tools; nichts angelegt, 03/05 und 03/09 unveraendert). Voraussetzung fuer den Test: Chrome-Erweiterung verbunden, Sitzung neu starten; der Trainer wurde gefragt, ob er den Wert selbst abliest oder die Seiten neutral umformuliert werden sollen (keine Antwort).
- Nicht getestet: Klickwege in der Weboberflaeche, tatsaechlicher Lauf zur Cron-Zeit, Take ownership. Limits (24 pro Tag, 10 Schedules) nur laut Doku.
- Am 2026-12-18 war die lokale README.md leer (0 Bytes, nicht von dieser Session; Ursache unbekannt) und wurde mit `git restore` wiederhergestellt.

## Seite 09-praxisprojekt-java/01-java-pipeline-mit-deployment.md, Stand 2026-12-18
- Getestet auf gitlab.com in training.tn1/t-java-pipeline (Variablen VM_USER=tln1) gegen die Bastion: alle Jobs gruen inkl. deploy-prod; Fehlerfaelle MwSt 1.16 (unit-test rot) und log4j-core 2.14.1 (image-scan rot, CVE-2021-44228) auf Branches ohne MR. Test-Container von tln1 danach entfernt, Projekt bleibt als Demo.
- Befund: `trivy fs` fragt fuer die pom.xml Maven Central ab (429 auf gitlab.com-Runnern), deshalb `--offline-scan`.
- Jumphost: `infra/jumphost-deploy-prepare.sh` legt je tlnN Schluessel `~/.ssh/deploy` und `~/deploy-info.txt` an (am 2026-12-17 auf client-sab ausgefuehrt). Ports: Test 8100+N, Prod 8200+N.
- Committet in 6cda678 (gepusht). Der Agenda-Eintrag in der README (Block "Praxisprojekt" vor Bonus) fehlte, weil die README am 2026-12-18 per `git restore` zurueckgesetzt wurde; am 2026-12-18 wieder eingefuegt.
- Nicht getestet: Web-IDE-Weg (Dateien anlegen wie ein Teilnehmer), MR-Widget, Rollback-Button, Schritt 6 (neue Version). Es gibt keine Screenshots der Uebung.
- Offen: kompletter Browser-Durchlauf mit Screenshots (Ziel-Ordner 09-praxisprojekt-java/bilder/, neues Projekt, Testbenutzer tln2, keine Schluessel im Bild). Am 2026-12-18 scheiterte das, weil in dieser und in einer zweiten Claude-Sitzung (herdr-Tab `java-test`) keine Chrome-Tools verfuegbar waren, obwohl der Trainer im Browser eingeloggt war. Voraussetzung: Chrome-Erweiterung verbunden, Sitzung danach neu starten. Aussage im Tab `java-test`, tln2 sei als Testbenutzer erlaubt, ist dort nur im Eingabefeld gesehen worden, nicht bestaetigt.

## Seite 03/08-ausgaben-im-job-log.md, Stand 2026-12-18
- Angelegt 2026-12-17 auf Wunsch des Trainers (Commit 63991e8, in der README unter Block 3, SVG bilder/15). Am 2026-12-18 wie ein Teilnehmer durchgespielt (Texte der Schritte 2 bis 6 woertlich uebernommen, per API in training.tn1/t-log-durchspielen, Projekt danach zum Loeschen vorgemerkt): Shared Runner, python:3.12-alpine. Alle Logs entsprechen Schritt 4 bis 6; Zeilen 1 und 2 (stdout/stderr) kommen teils vertauscht (steht jetzt im Text). Artefakt app.log per API abgerufen (Inhalt stimmt). Job mit `exit 1` im after_script: cat laeuft, Artefakt wird hochgeladen.
- Befund und Korrektur: Die Seite sagte, in einem eigenen Skript genuege `set -o pipefail`. Falsch: ohne `-e` laeuft das Skript weiter und der Job bleibt gruen (getestet). Mit `set -eo pipefail` wird er rot. Text angepasst, committet in 6cda678.
- Befund Teilnehmer-Fehler am 2026-12-18 (training.tn1/pipeline-training, gelesen per API): `hallo.sh` und alle anderen Dateien hatten CRLF (ab dem ersten Commit, aus der Zwischenablage beim Einfuegen im Web-Editor; Quelle vermutet Windows/Guacamole, nicht geprueft; die Uebungs-md hat keine `\r`). Folgen: `set -x` in `hallo.sh` gibt `set: line 2: illegal option -` (exit 2); `./hallo.sh` gibt `/bin/sh: eval: line N: ./hallo.sh: not found` (exit 127) auch mit `chmod +x` im script, weil der Shebang `/bin/sh\r` lautet; `sh hallo.sh` ohne `set -x` laeuft gruen. YAML und Python vertragen CRLF. Ohne chmod: `Permission denied` (exit 126), Dateimodus im Repo 100644.
- Fix getestet auf gitlab.com (Shared Runner, python:3.12-alpine, Projekt t-crlf-pruefen, zum Loeschen vorgemerkt): `dos2unix hallo.sh`, `chmod +x hallo.sh`, `./hallo.sh` gruen; ohne dos2unix rot (not found). `dos2unix` ist in Alpine als BusyBox-Befehl vorhanden. Lokal in Alpine getestet: `sed -i 's/\r$//'`, `tr -d '\r' < hallo.sh > hallo-lf.sh`, `tr -d '\r' < hallo.sh | sh` (Original bleibt unveraendert, nichts wird committet). Die Seite hat dos2unix-Zeilen (Commit c57511a, vom Trainer). Offen: ob ein eigener Hinweis-Abschnitt zu CRLF (beide Fehlerbilder, `sed`/`tr`-Alternativen, Web IDE LF umstellen) dazukommt; Web-IDE-Umstellung nicht getestet.
- Nicht getestet: Klickwege in der Weboberflaeche (Projekt, Web-Editor, Job-Anzeige, Artefakt-Download per Klick), Darstellung der roten allow_failure-Jobs als Warnung, `2>&1 | tee`, Java-Console-Appender (nur Kenntnisstand), SVG nur als XML geprueft.

## Seite 07-gitlab-ci-docker/04-image-mit-buildah-und-scan.md, Stand 2026-12-18
- Angelegt 2026-12-18 auf Wunsch des Trainers (Commit 0b67ea1, in der README unter Block 7, SVG bilder/image-mit-buildah-und-scan.svg). Getestet per API auf gitlab.com in training.tn1/t-buildah-scan (public, bleibt als Demo): Buildah (quay.io/buildah/stable, vfs, chroot) baut und pusht auf dem Shared Runner; Component `gitlab.com/components/container-scanning/container-scanning@5.2.0` (GitLab-maintained, Trivy) scannt das Image, Report-Artefakt vorhanden; Gate-Job mit jq gruen bei nginx:alpine (19 Funde, 0 Critical), rot bei nginx:1.14-alpine auf Branch `alt` (5 Critical).
- Befund: Die Component hat allow_failure: true und bricht nie ab, deshalb das Gate. Ob Buildah ohne vfs/chroot scheitert, wurde nicht getestet.
- Erklaerung im Chat (2026-12-18): Gate-Job = Job, der per `exit 1` die Pipeline stoppt; die zwei jq-Zeilen zaehlen die Funde je Schweregrad und die Critical-Funde (Schwelle im Filter aenderbar). Klickwege, Security-Reiter und SVG/PDF der Seite weiter nicht angesehen.
- Offen: Jib (Maven-Plugin, ohne Dockerfile) als kurzer Java-Zusatz wurde angeregt, nicht entschieden. Branch `alt` und Projekt t-buildah-scan bleiben als Demo stehen.
- Nicht getestet: Klickwege (Explore > CI/CD Catalog, Job artifacts > Browse), Security-Reiter/Vulnerability Report (Premium/Ultimate nur nach Kenntnisstand), Component aus dem Catalog von Dritten, Anzahl der Funde aendert sich taeglich.


## Seite bonus/20-annotations-links-am-job.md, Stand 2026-12-18
- Angelegt 2026-12-18 auf Wunsch des Trainers (Commit siehe git log, in der README unter Bonus, keine SVG). Per API getestet in training.tn1/t-annotations (Projekt bleibt als Demo): Pipeline mit zwei Abschnitten gruen, Job-Artefakt file_type `annotations` (gl-annotations.json.gz) vorhanden. Fehlerfaelle: JSON-Liste statt Objekt (400 "Annotations files must be a JSON object") und kaputtes JSON (400 parse error) machen den Job rot.
- Nicht getestet: wie und wo die Links auf der Job-Seite genau aussehen (Klickweg und Seitenleiste nur nach Doku, nicht angesehen), Mindestversion, Limits.

## Seite bonus/12-reports-und-meldungen-im-merge-request.md, Durchlauf mit Screenshots, Stand 2026-12-18
- Auf Wunsch des Trainers ("Uebung durchfuehren, mit Screenshots, ins Dokument einbauen") begonnen. Per API nach Text der Schritte 1 bis 3 in training.tn1/mr-reports-tn1 (Projekt-ID 90465414, privat, bleibt vorerst) durchgespielt: main gruen, Branch feature/fehler (DEMO_FEHLER 1) mit MR !1, Pipeline im MR rot wie beschrieben.
- Screenshots fehlen noch: der Chrome-Tab war bei gitlab.com nicht angemeldet (Passwort traegt Claude nicht ein). Der Trainer muss sich als training.tn1 im Chrome-Tab anmelden; danach MR !1 aufnehmen (Screenshot-Tool mit save_to_disk), zuschneiden, unter bonus/bilder/ui-mr12-*.png ablegen und in die Seite einbinden.
- Offen, noch nicht gesehen: Schritt 4 (Widgets), Schritt 5 (Kommentar-Job mit Project Access Token), Schritt 6 (To-Do mit Auto-merge). Beim Durchlauf pruefen, ob der feste Fingerprint `demo-regel-readme-1` im MR kein neues Finding ergibt (Abweichung zum Text, siehe Abschnitt oben); dann Schritt 4 anpassen.

## Seite 03/10-matrix.md, Stand 2026-12-18
- Angelegt 2026-12-18 auf Wunsch des Trainers (Commits 6cb3d5f und 7fef978, in der README unter Block 3, zwei SVG-Grafiken bilder/17 und bilder/18, die Ueberblicks-Grafik 18 steht auf Wunsch des Trainers gleich unter der Ueberschrift). Auf gitlab.com in training.tn1/t-matrix (Projekt-ID 90466158, bleibt als Demo) per API getestet, Shared Runner: Schritt 1 (3 Jobs), Schritt 2 (Kreuzprodukt, 4 Jobs), Schritt 3 (mehrere Eintraege, 4 Jobs), Schritt 4 (build-app mit Artefakt, `needs` auf alle und auf `matrix: VERSION: "3.13"`, alles gruen), Schritt 5 (Python 3.9: `match` ergibt SyntaxError, `nur-neueste` gruen, `alle` skipped).
- Nicht getestet: Klickwege in der Weboberflaeche, Limit 200 Jobs und Hinweis zu `parallel: <Zahl>` (CI_NODE_INDEX) nur aus Kenntnisstand, `allow_failure` an Matrix-Jobs, `rules` mit Matrix-Variablen, SVG nur lokal gerendert. Die Ueberblicks-Grafik 18 wurde nach der letzten kleinen Textkuerzung nicht erneut angesehen. README.pdf enthaelt die Seite noch nicht (Workflow nicht ausgeloest).

## Aufraeumen nach Kurs 17./18.12., Stand 2026-12-18
- Accounts training.tn1 bis tn12 mit dem Skill `training-gitlab-accounts-reset` geleert (50 Projekte endgueltig geloescht, per Dry-Run nachgeprueft: 0 Projekte, 0 eigene Gruppen; SSH-Keys bleiben). Damit gibt es auch die Demo-Projekte dieses Tages nicht mehr (z. B. t-java-pipeline, t-buildah-scan, t-annotations, mr-reports-tn1); die Testergebnisse oben gelten fuer den damaligen Stand. Der offene Browser-Durchlauf mit Screenshots (Java-Praxisprojekt, bonus/12) braucht neue Projekte.
- Bastion `client-sab` und DNS-Eintrag `client-sab.do.t3isp.de` mit `destroy-client.sh sab` abgebaut. Kein DOKS-Cluster vorhanden.
- Yopad gitlab-ci-cd geleert (Loeschen nicht moeglich, Etherpad verlangt ein Pad-Loeschtoken des Erstellers). Inhalt gesichert als yopad-gitlab-ci-cd-2026-12-17_18.txt im pCloud-Ordner "2026-12-17 CI-CD mit GitLab CI".
- GitLab-Mails an die tn-Adressen (118) nach "Geloeschte Elemente" verschoben, nichts endgueltig geloescht.
- Offen: API-Token fuer training.tn1 (~/.cache/claude-tok/gl, GITLAB_TOKEN_TN1) in GitLab widerrufen; Runner `k8s-tln1` (#61190560) ungeklaert.
