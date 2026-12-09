# Pipeline Trigger und Parameter

## Ziel

  * Eine Pipeline von Hand mit Parametern (Variablen) starten
  * Eine Pipeline von aussen per Trigger-Token anstossen
  * Eine Pipeline zeitgesteuert (Schedule) laufen lassen
  * Im Job erkennen, wodurch die Pipeline gestartet wurde

## Voraussetzung

  * Projekt `pipeline-training` aus Block 2

## Hintergrund

Eine Pipeline startet nicht nur durch einen Push. Die Variable `CI_PIPELINE_SOURCE`
sagt dem Job, was der Ausloeser war:

| Ausloeser | `CI_PIPELINE_SOURCE` |
|-----------|----------------------|
| Push in einen Branch | `push` |
| Per Hand ueber die Weboberflaeche | `web` |
| Per API (`POST /pipeline`) | `api` |
| Per Trigger-Token | `trigger` |
| Zeitplan | `schedule` |

![Fuenf Wege, eine Pipeline zu starten](bilder/12-fuenf-wege-pipeline-starten.svg)

## Schritt 1: Pipeline-Datei

  * **Build** -> **Pipeline editor**, Inhalt ersetzen:

```
stages:
  - deploy

variables:
  DEPLOY_ENV: "dev"

deploy-job:
  stage: deploy
  script:
    - echo "Deploy nach $DEPLOY_ENV"
    - echo "Pipeline-Quelle = $CI_PIPELINE_SOURCE"

nur-bei-trigger:
  stage: deploy
  script:
    - echo "Diese Pipeline wurde von aussen angestossen (Trigger-Token)"
  rules:
    - if: $CI_PIPELINE_SOURCE == "trigger"

nur-bei-zeitplan:
  stage: deploy
  script:
    - echo "Diese Pipeline kommt aus einem Zeitplan (Schedule)"
  rules:
    - if: $CI_PIPELINE_SOURCE == "schedule"
```

  * Committen
  * Im Job-Log von `deploy-job` steht: `Deploy nach dev` und `Pipeline-Quelle = push`
  * Die Jobs `nur-bei-trigger` und `nur-bei-zeitplan` laufen nicht, denn ihre `rules` passen nicht

## Schritt 2: Pipeline mit Parameter starten

### Zuerst: Variablen beim Start erlauben

Neue Projekte erlauben es **nicht**, beim Start einer Pipeline eine Variable mitzugeben
(Sicherheitseinstellung, kein Tarif-Limit). Das schaltest du im Projekt frei:

  * **Settings** -> **CI/CD** -> Abschnitt **Variables**
  * **Minimum role to use pipeline variables**: von `No one allowed` auf `Developer` stellen
    (zur Wahl stehen `No one allowed`, `Owner`, `Maintainer`, `Developer`)
  * **Save changes**

Diese Einstellung gilt auch fuer Variablen, die du per Trigger-Token oder API mitgibst.

### Dann: Pipeline starten

  * **Build** -> **Pipelines** -> **New pipeline**
  * **Run for branch name or tag**: `main`
  * Unter **Variables**: **Variable key** `DEPLOY_ENV`, **Variable value** `prod`
  * **New pipeline** klicken

**Erwartet** im Log von `deploy-job`:

```
Deploy nach prod
Pipeline-Quelle = web
```

Die per Hand gesetzte Variable ueberschreibt den Standardwert `dev` aus der Datei.
Beim Start ueber die API (`POST /projects/<id>/pipeline`) kommt dasselbe heraus,
nur mit `Pipeline-Quelle = api` (so getestet).

## Schritt 3: Pipeline per Trigger-Token von aussen starten

Das braucht man, wenn ein anderes System (Skript, anderes Projekt, Webhook) deine Pipeline starten soll.

  * **Settings** -> **CI/CD** -> **Pipeline trigger tokens** -> **Add new token**
  * Beschreibung z.B. `training`, danach den Token kopieren
  * Die **Project ID** steht unter **Settings** -> **General** ganz oben

Aufruf im Terminal (Platzhalter ersetzen, Token nicht in Chats oder Repos ablegen):

```
curl --request POST \
  --form "token=<TRIGGER-TOKEN>" \
  --form "ref=main" \
  --form "variables[DEPLOY_ENV]=staging" \
  "https://gitlab.com/api/v4/projects/<PROJECT-ID>/trigger/pipeline"
```

**Erwartet:** Als Antwort kommt JSON mit der Pipeline (`"source":"trigger"`). In der Pipeline laufen
`deploy-job` und `nur-bei-trigger`:

```
Deploy nach staging
Pipeline-Quelle = trigger
```

## Schritt 4: Zeitplan (Schedule)

  * **Build** -> **Pipeline schedules** -> **New schedule**
  * Einstellungen:

```
Description:      nachts
Interval Pattern: Custom, 0 3 * * *     (jeden Tag um 3:00 Uhr)
Timezone:         Berlin
Select target branch or tag:  main
```

  * **Create pipeline schedule**
  * Zum Testen nicht bis 3 Uhr warten: in der Liste auf **Play** (Pfeil-Symbol) klicken

**Erwartet:** Es laufen `deploy-job` und `nur-bei-zeitplan`. Im Log:

```
Deploy nach dev
Pipeline-Quelle = schedule
```

Die fuenf Felder des Cron-Ausdrucks sind: Minute, Stunde, Tag, Monat, Wochentag.

## Zusammenfassung

| Ziel | Weg | Was kommt im Job an? |
|------|-----|----------------------|
| Parameter per Hand | **New pipeline** + Variable | `DEPLOY_ENV=prod`, Quelle `web` |
| Von aussen anstossen | Trigger-Token + `curl` | Variable aus `variables[...]`, Quelle `trigger` |
| Regelmaessig | Pipeline schedule | Quelle `schedule` |
| Job nur fuer bestimmte Ausloeser | `rules: if: $CI_PIPELINE_SOURCE == ...` | Job laeuft nur dann |

## Aufraeumen

  * Den Schedule loeschen (**Build** -> **Pipeline schedules** -> Muelleimer), sonst laeuft er jede Nacht
  * Den Trigger-Token unter **Settings** -> **CI/CD** -> **Pipeline trigger tokens** widerrufen
