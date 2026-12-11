# Job-Dauer und Wartezeit: Analyse, API und Monitoring

![Job-Dauer und Monitoring im Ueberblick](bilder/monitoring-job-dauer.svg)

## Ziel

  * Den Unterschied zwischen **duration** und **queued_duration** kennen
  * Die Zahlen in der Weboberflaeche (**Analyze**) finden
  * Die Zahlen ueber die **REST API** abfragen (`curl` + `jq`)
  * Ein Monitoring aufbauen: **Exporter**, **Prometheus**, **Grafana**, Alarm
  * Wissen, dass GitLab selbst keinen Alarm "Job dauert laenger als sonst" mitbringt

## Hintergrund

| Begriff | Bedeutung |
|---------|-----------|
| `duration` | Laufzeit des Jobs auf dem Runner (in Sekunden) |
| `queued_duration` | Wartezeit, bis ein Runner den Job uebernimmt (in Sekunden) |
| Pipeline `duration` | Gesamtlaufzeit der Pipeline |

Eine "langsame Pipeline" hat zwei verschiedene Ursachen:

  * Der Job selbst ist langsam: Skript, Tests, Image-Download. Hilft: Cache, `needs`, schnellere Befehle.
  * Der Job wartet auf einen Runner (hohe `queued_duration`). Hilft: mehr Runner, mehr `concurrent`, passende Tags.

Ohne beide Zahlen weisst du nicht, welches von beiden dein Problem ist.

## Schritt 1: Testprojekt mit unterschiedlichen Jobs

  * Neues Projekt `t-monitoring`, **Build** -> **Pipeline editor**:

```
stages:
  - build
  - test

schnell:
  stage: build
  script:
    - echo "schnell"

langsam:
  stage: test
  script:
    - sleep 40

mittel:
  stage: test
  script:
    - sleep 15

wartet-auf-runner:
  stage: test
  tags:
    - gpu
  script:
    - echo "haengt in der Queue"
```

  * Committen. Der Job `wartet-auf-runner` bleibt auf `pending` (kein Runner hat den Tag `gpu`)
  * Warte, bis die anderen drei Jobs gruen sind
  * Pipeline **abbrechen** (Cancel), sonst bleibt sie offen

## Schritt 2: Zahlen in der Weboberflaeche

  * Pipeline oeffnen: oben stehen `Duration` und `Queued`, jeder Job zeigt seine Dauer
  * Einen Job oeffnen: in der rechten Spalte steht `Queued for ... seconds`
  * Tab **Needs** in der Pipeline: zeigt den kritischen Pfad, also die Jobs, die die Gesamtdauer bestimmen
  * **Analyze** -> **CI/CD analytics** (im Projekt und in der Gruppe): Erfolgsquote und Pipeline-Dauer ueber die Zeit

Was die Seite **Analyze** genau anzeigt (zum Beispiel Auswertung pro Job oder die langsamsten Jobs),
haengt von GitLab-Version und Tarif ab. Schau auf deiner Instanz nach, was dort steht.
Einen Alarm bei zu langen Jobs gibt es dort nicht, die Seite ist nur eine Auswertung.

## Schritt 3: Zahlen ueber die API

### Token anlegen

  * **User Settings** -> **Access tokens** -> **Add new token**
  * Name `monitoring`, Scope **read_api**, Ablaufdatum setzen
  * Token kopieren und im Terminal ablegen (nicht in die Pipeline-Datei schreiben):

```
export GITLAB_TOKEN=<dein-token>
```

### Endpunkte

| Endpunkt | Liefert |
|----------|---------|
| `GET /projects/:id/jobs` | Alle Jobs des Projekts mit `duration` und `queued_duration` |
| `GET /projects/:id/pipelines` | Liste der Pipelines (Status, ID) |
| `GET /projects/:id/pipelines/:pipeline_id` | Eine Pipeline mit `duration` und `queued_duration` |
| `GET /projects/:id/pipelines/:pipeline_id/jobs` | Jobs einer Pipeline |

Die `:id` ist die Projekt-ID oder der Pfad mit `%2F` statt `/`, zum Beispiel `training.tn1%2Ft-monitoring`.
Nuetzliche Parameter: `per_page=100` (maximal 100), `page=2`, `scope[]=success`.

### Alle Jobs mit Dauer und Wartezeit

```
curl -s --header "PRIVATE-TOKEN: $GITLAB_TOKEN" "https://gitlab.com/api/v4/projects/training.tn1%2Ft-monitoring/jobs?per_page=100" | jq -r '.[] | [.name, .status, .duration, .queued_duration] | @tsv'
```

Ergebnis (so getestet, `duration` und `queued_duration` gekuerzt):

```
wartet-auf-runner  pending                  75.1
mittel             success  28.2            0.09
langsam            success  49.1            0.09
schnell            success  23.0            0.07
```

Der Job `wartet-auf-runner` hat noch keine `duration` (leer), aber eine `queued_duration`,
die waehrend des Wartens weiter waechst.

### Die fuenf langsamsten Jobs

```
curl -s --header "PRIVATE-TOKEN: $GITLAB_TOKEN" "https://gitlab.com/api/v4/projects/training.tn1%2Ft-monitoring/jobs?per_page=100&scope[]=success" | jq -r 'sort_by(-.duration) | .[:5][] | "\(.duration|floor)s\t\(.name)"'
```

Ergebnis:

```
49s	langsam
28s	mittel
22s	schnell
```

Mit `sort_by(-.queued_duration)` bekommst du stattdessen die Jobs mit der laengsten Wartezeit.

### Eine Pipeline

```
curl -s --header "PRIVATE-TOKEN: $GITLAB_TOKEN" "https://gitlab.com/api/v4/projects/training.tn1%2Ft-monitoring/pipelines/<pipeline-id>" | jq '{id, status, duration, queued_duration}'
```

Solange die Pipeline laeuft, sind `duration` und `queued_duration` `null`.
Mit dem Token geht das auch in einem Skript oder Cronjob. Das ist die einfachste Form von Monitoring,
aber ohne Verlauf und ohne Alarm.

## Schritt 4: Monitoring mit Exporter, Prometheus und Grafana

### Welche Komponenten

| Komponente | Aufgabe | Port |
|------------|---------|------|
| **gitlab-ci-pipelines-exporter** | Fragt die GitLab API ab und macht daraus Metriken | 8080 |
| **GitLab Runner** (eingebaut) | Liefert Metriken ueber sich selbst: Slots, Concurrency, Jobs | 9252 |
| **Prometheus** | Holt die Metriken ab, speichert sie, prueft Alarm-Regeln | 9090 |
| **Grafana** | Zeigt die Daten als Diagramme | 3000 |
| **Alertmanager** | Verschickt die Alarme (Mail, Slack, Mattermost) | 9093 |

Der Exporter ist ein Community-Projekt (`mvisonneau/gitlab-ci-pipelines-exporter`), kein Teil von GitLab.

### Exporter konfigurieren

  * Datei `config.yml`:

```
log:
  level: info
gitlab:
  url: https://gitlab.com
pull:
  projects_from_wildcards:
    on_init: true
project_defaults:
  pull:
    pipeline:
      jobs:
        enabled: true
projects:
  - name: training.tn1/t-monitoring
```

`jobs: enabled: true` ist wichtig. Ohne diese Zeile gibt es nur Pipeline-Metriken, keine pro Job.

Das Token gehoert **nicht** in die Datei. Der Exporter liest es aus der Umgebungsvariable `GCPE_GITLAB_TOKEN`.
Ein Platzhalter wie `${GITLAB_TOKEN}` in der `config.yml` wird **nicht** ersetzt, der Exporter meldet dann `401 Unauthorized`.

### Exporter starten

```
docker run -d --name exporter -p 8080:8080 -e GCPE_GITLAB_TOKEN="$GITLAB_TOKEN" -v $PWD/config.yml:/etc/config.yml quay.io/mvisonneau/gitlab-ci-pipelines-exporter:latest run --config /etc/config.yml
```

Nach etwa 30 Sekunden:

```
curl -s localhost:8080/metrics | grep -E '^gitlab_ci_pipeline_(duration|job_duration|job_queued_duration)'
```

Ergebnis (so getestet, Labels gekuerzt):

```
gitlab_ci_pipeline_duration_seconds 72
gitlab_ci_pipeline_job_duration_seconds{job_name="langsam"} 49.14
gitlab_ci_pipeline_job_duration_seconds{job_name="mittel"} 28.27
gitlab_ci_pipeline_job_duration_seconds{job_name="schnell"} 23.0
gitlab_ci_pipeline_job_queued_duration_seconds{job_name="langsam"} 0.09
gitlab_ci_pipeline_job_queued_duration_seconds{job_name="wartet-auf-runner"} 84.49
```

| Metrik | Bedeutung |
|--------|-----------|
| `gitlab_ci_pipeline_duration_seconds` | Dauer der letzten Pipeline |
| `gitlab_ci_pipeline_job_duration_seconds` | Dauer pro Job (Label `job_name`) |
| `gitlab_ci_pipeline_job_queued_duration_seconds` | Wartezeit pro Job |
| `gitlab_ci_pipeline_job_status` | Status pro Job |
| `gitlab_ci_pipeline_job_run_count` | Wie oft der Job gelaufen ist |

### Runner-Metriken einschalten

In der `config.toml` des Runners:

```
concurrent = 4
listen_address = ":9252"
```

Danach liefert der Runner unter `:9252/metrics` zum Beispiel `gitlab_runner_concurrent`,
`gitlab_runner_version_info` und `gitlab_runner_worker_slots_number` (so auf einem frischen Runner getestet).
Die Metriken zu laufenden Jobs (`gitlab_runner_jobs`, `gitlab_runner_job_duration_seconds`) kommen dazu,
sobald ein Runner registriert ist und Jobs ausfuehrt. Diese haben wir hier nicht selbst geprueft.

Beim Helm-Chart des Kubernetes-Runners (siehe Seite "Kubernetes-Runner") gibt es dafuer in den `values.yml`
den Block `metrics: enabled: true`. Auch das ist nur nach Doku beschrieben.

### Prometheus anbinden

Datei `prometheus.yml`:

```
global:
  scrape_interval: 30s

rule_files:
  - regeln.yml

scrape_configs:
  - job_name: gitlab-ci-exporter
    static_configs:
      - targets: ['gitlab-ci-exporter:8080']
  - job_name: gitlab-runner
    static_configs:
      - targets: ['gitlab-runner:9252']
```

Die Namen in `targets` sind Beispiele. Setze die DNS-Namen oder IPs deiner Hosts ein.
Im Kubernetes-Cluster nimmt man stattdessen einen `ServiceMonitor` (Prometheus Operator).

### Alarm-Regeln

Datei `regeln.yml`:

```
groups:
  - name: gitlab-ci
    rules:
      - alert: JobWartetLange
        expr: gitlab_ci_pipeline_job_queued_duration_seconds > 120
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "Job {{ $labels.job_name }} wartet seit ueber 2 Minuten auf einen Runner"

      - alert: JobDoppeltSoLangsam
        expr: |
          gitlab_ci_pipeline_job_duration_seconds
            > 2 * avg_over_time(gitlab_ci_pipeline_job_duration_seconds[7d])
        for: 10m
        labels:
          severity: warning
        annotations:
          summary: "Job {{ $labels.job_name }} dauert doppelt so lange wie im 7-Tage-Schnitt"
```

Die Syntax beider Dateien haben wir mit `promtool check config` geprueft (Ergebnis: valid, 2 Regeln).
Einen laufenden Prometheus mit Alarm haben wir nicht aufgebaut.

### Grafana

  * Datenquelle: Prometheus
  * Diagramm "Langsamste Jobs": `topk(5, gitlab_ci_pipeline_job_duration_seconds)`
  * Diagramm "Wartezeit": `max(gitlab_ci_pipeline_job_queued_duration_seconds)`
  * Diagramm "Trend eines Jobs": `gitlab_ci_pipeline_job_duration_seconds{job_name="langsam"}` ueber 30 Tage

Fuer den Exporter gibt es fertige Dashboards in der Grafana-Dashboard-Suche. Importiere eines und passe es an.

## Schritt 5: Zu lange Jobs hart begrenzen

Monitoring meldet. Ein Limit bricht ab. Beides zusammen ist sinnvoll:

```
langsam:
  stage: test
  timeout: 10m
  script:
    - sleep 40
```

  * `timeout:` im Job: bricht den Job nach der Zeit ab
  * Projekt-Einstellung **Settings** -> **CI/CD** -> **General pipelines** -> **Timeout** (Standard 1 Stunde)
  * Der Runner hat ein eigenes Maximum. Der kleinere Wert gewinnt.

## Aufraeumen

```
docker rm -f exporter
```

  * Projekt `t-monitoring` loeschen: **Settings** -> **General** -> **Advanced** -> **Delete project**
  * Das Access Token unter **User Settings** -> **Access tokens** widerrufen

## Zusammenfassung

| Frage | Antwort |
|-------|---------|
| Wie lange lief ein Job? | `duration` (Job-Seite, API, Metrik `..._job_duration_seconds`) |
| Wie lange hat er gewartet? | `queued_duration` (Job-Seite, API, Metrik `..._job_queued_duration_seconds`) |
| Schneller Blick im Browser | **Analyze** -> **CI/CD analytics**, Tab **Needs** |
| Skript oder Cronjob | REST API mit `curl` und `jq` |
| Verlauf und Alarm | Exporter + Prometheus + Grafana + Alertmanager |
| Zu lange Jobs stoppen | `timeout:` im Job |
