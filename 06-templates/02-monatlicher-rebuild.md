# Monatlicher Rebuild von vielen Apps (Orchestrator, Template, Trigger)

![Monatlicher Rebuild: ein Schedule, viele Apps](bilder/monatlicher-rebuild.svg)

## Ziel

  * Viele Apps (hier 3 Dummy-Apps, im Projekt z. B. 30 Java-Apps) **einmal im Monat** neu bauen und deployen
  * Die Pipeline-Logik **einmal** in einem versionierten Template pflegen
  * Mit einem **Orchestrator-Projekt** und `trigger:` alle App-Pipelines anstossen
  * Sehen, was passiert, wenn **eine** App scheitert

## Hintergrund (Walkthrough)

Ausgangslage: Alle 30 Tage sollen die Images aller Apps neu gebaut werden (z. B. wegen neuer
Base-Images und Sicherheitsupdates) und anschliessend deployed werden.

### Ein Repo pro App oder ein Monorepo?

| | Ein Repo pro App | Monorepo |
|---|---|---|
| Rechte, Secrets | pro App und pro Team trennbar | gelten fuer alles |
| Releases, Tags | pro App | ein Tag fuer das ganze Repo |
| Fehler | bleibt bei der einen App | stoert die anderen mit |
| Pipeline | immer gleich, pro App | `rules:changes`, Child-Pipelines, Eigenbau |
| Wachstum | App Nr. 31 = neues Repo aus Vorlage | Pipeline-Logik waechst mit |
| Einstieg | mehr Aufbau (Trigger, Rechte) | zunaechst einfacher |

**Empfehlung:** ein Repo pro App, wenn mehrere Teams beteiligt sind oder die Anzahl waechst.
Ein Monorepo ist vertretbar, wenn **ein** Team alle Apps betreut und die Apps eng zusammenhaengen.

### Die Bausteine

| Projekt | Aufgabe | Wer pflegt es |
|---------|---------|---------------|
| `rebuild-templates` | Template `java-image.yml` (build, image, deploy), versioniert per Tag | Plattform-Team |
| `app-a`, `app-b`, `app-c` | Binden das Template per `include` mit festem `ref` ein | jeweils das App-Team |
| `rebuild-all` | Schedule plus `trigger:` auf alle Apps | Plattform-Team |

Merke: Die Apps rufen das Template auf. Der Orchestrator ruft die **Pipelines der Apps** auf
und kennt das Template nicht.

## Voraussetzung

  * Block 6, Seite "Templates: wiederverwenden und versionieren" (include, Tags, inputs)
  * Ein GitLab-Account mit dem Recht, Projekte anzulegen

Im Text steht `<DEIN-BENUTZERNAME>` fuer deinen GitLab-Benutzernamen, z. B. `training.tn5`.

## Schritt 1: Fuenf Projekte anlegen

  * **+** -> **New project/repository** -> **Create blank project**, jeweils mit **Initialize
    repository with a README**
  * `rebuild-templates` (Visibility **Public**, damit die Apps es ohne Extra-Rechte einbinden koennen)
  * `app-a`, `app-b`, `app-c` (Private)
  * `rebuild-all` (Private)

## Schritt 2: Das Template

  * Im Projekt `rebuild-templates`: neue Datei `templates/java-image.yml`:

```
spec:
  inputs:
    app_name:
    java_version:
      default: "21"
---
stages:
  - build
  - image
  - deploy

build:
  stage: build
  image: alpine:3.20
  script:
    - echo "Baue $[[ inputs.app_name ]] mit Java $[[ inputs.java_version ]]"
    - mkdir -p target
    - echo "dummy-jar" > target/$[[ inputs.app_name ]].jar
  artifacts:
    paths:
      - target/

image-bauen:
  stage: image
  image: alpine:3.20
  script:
    - TAG="$(date +%F)-$CI_COMMIT_SHORT_SHA"
    - echo "Rebuild = ${REBUILD:-false}"
    - echo "docker build --pull --no-cache -t $CI_REGISTRY_IMAGE:$TAG ."
    - ls target/
    - echo "IMAGE_TAG=$TAG" > tag.env
  artifacts:
    reports:
      dotenv: tag.env

deploy:
  stage: deploy
  image: alpine:3.20
  script:
    - echo "Deploy $[[ inputs.app_name ]] mit Image $CI_REGISTRY_IMAGE:$IMAGE_TAG"
```

  * Das ist eine **Dummy-Pipeline** ohne Maven und ohne echtes Image. Im Projekt stehen an
    diesen Stellen `mvn -B package`, ein Kaniko-Build (siehe Block 7) und das echte Deploy.
  * Der Tag des Images enthaelt das **Datum**. Sonst wuerde ein Rebuild desselben Commits den
    alten Tag ueberschreiben.
  * Der Job heisst **nicht** `image`: Das ist ein reserviertes Schluesselwort und gibt einen YAML-Fehler.
  * `app_name` hat keinen Standardwert und ist damit **Pflicht**. `java_version` hat einen.
  * `IMAGE_TAG` wandert per `dotenv` vom Job `image-bauen` in den Job `deploy`.

  * Testpipeline im Template-Projekt: neue Datei `.gitlab-ci.yml`:

```
include:
  - local: templates/java-image.yml
    inputs:
      app_name: testapp
```

  * Committen, die Pipeline muss gruen werden
  * **Code** -> **Tags** -> **New tag**: `v1.0.0` von `main`

## Schritt 3: Die drei Apps

  * In `app-a`: neue Datei `.gitlab-ci.yml`:

```
include:
  - project: '<DEIN-BENUTZERNAME>/rebuild-templates'
    ref: v1.0.0
    file: '/templates/java-image.yml'
    inputs:
      app_name: app-a

workflow:
  rules:
    - if: $CI_PIPELINE_SOURCE == "pipeline"
    - if: $CI_PIPELINE_SOURCE == "web"
    - if: $CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH
```

  * Dieselbe Datei in `app-b` und `app-c`, dort jeweils `app_name: app-b` bzw. `app-c`
  * `workflow:rules` legt fest, wann die Pipeline laeuft: bei einem Trigger von aussen
    (`pipeline`), von Hand (`web`) und bei einem Commit auf `main`
  * Nach dem Commit laeuft in jeder App eine Pipeline. Ziel: `build`, `image-bauen`, `deploy` gruen.
    Im Log von `deploy` steht `Deploy app-a mit Image ...:<Datum>-<Commit>`

## Schritt 4: Der Orchestrator

  * In `rebuild-all`: neue Datei `.gitlab-ci.yml`:

```
stages:
  - rebuild
  - report

rebuild:
  stage: rebuild
  parallel:
    matrix:
      - APP: [app-a, app-b, app-c]
  trigger:
    project: $CI_PROJECT_NAMESPACE/$APP
    branch: main
    strategy: depend
  variables:
    REBUILD: "true"
  rules:
    - if: $CI_PIPELINE_SOURCE == "schedule"
    - if: $CI_PIPELINE_SOURCE == "web"

report:
  stage: report
  image: alpine:3.20
  script:
    - echo "Rebuild-Lauf beendet, Details in $CI_PIPELINE_URL"
  rules:
    - if: $CI_PIPELINE_SOURCE == "schedule"
      when: always
    - if: $CI_PIPELINE_SOURCE == "web"
      when: always
```

  * `parallel:matrix` erzeugt aus **einem** Job drei Jobs (`rebuild: [app-a]` usw.)
  * `trigger:` startet die Pipeline in einem **anderen Projekt**. `$CI_PROJECT_NAMESPACE`
    ist dein Benutzername, so steht kein Name fest im Code.
  * `strategy: depend`: Der Trigger-Job wartet auf die App-Pipeline und uebernimmt ihren Status
  * `variables: REBUILD` wird an die App-Pipeline weitergegeben (im Job `image-bauen` zu sehen)
  * `report` laeuft mit `when: always` auch dann, wenn ein App-Rebuild gescheitert ist

  * Ausprobieren: **Build** -> **Pipelines** -> **New pipeline** (Source `web`)

**Erwartet:** drei Trigger-Jobs, jeder verweist auf eine Pipeline in `app-a`, `app-b`, `app-c`.
Im Log von `image-bauen` in einer App steht `Rebuild = true`.

## Schritt 5: Der Schedule

  * In `rebuild-all`: **Build** -> **Pipeline schedules** -> **New schedule**

```
Description:       Monatlicher Rebuild
Interval Pattern:  Custom: 0 3 1 * *
Target branch:     main
```

  * Die Pipeline startet damit am **1. jedes Monats um 3 Uhr**
  * GitLab-Schedules kennen nur Cron, kein "alle 30 Tage". "Monatlich" ist in der Praxis genug.
  * Zum Testen: beim Schedule auf **Run scheduled pipeline** klicken (Play-Symbol)
  * Der Schedule gehoert dem Benutzer, der ihn anlegt oder uebernimmt. Die Trigger laufen mit dessen
    Rechten. Er braucht also Zugriff auf alle App-Projekte (am besten ein Service-Account).

## Schritt 6: Fehlerfall, eine App scheitert

  * In `app-b` am Ende der `.gitlab-ci.yml` anfuegen und committen:

```
build:
  script:
    - echo "Compile-Fehler in app-b"
    - exit 1
```

  * In `rebuild-all` eine neue Pipeline starten (Source `web`)

**Erwartet:**

```
rebuild: [app-a]   gruen
rebuild: [app-b]   rot (Pipeline in app-b: build fehlgeschlagen)
rebuild: [app-c]   gruen
report             gruen (when: always)
```

  * Die Gesamtpipeline im Orchestrator ist **rot**, die anderen Apps wurden trotzdem gebaut
  * Das App-Team von `app-b` sieht den Fehler in der **eigenen** Pipeline und kann den Job
    wiederholen, ohne den Orchestrator anzufassen
  * Danach den Fehler in `app-b` wieder entfernen

## Von 3 auf 30 Apps

Diese Punkte sind **nicht** Teil der Uebung, aber fuer den Betrieb wichtig:

  * **Liste der Apps:** Statt die Matrix zu pflegen, die Apps ueber die Group API oder ein
    Topic (z. B. `monthly-rebuild`) ermitteln und daraus eine dynamische Child-Pipeline erzeugen.
  * **Mehrere Teams:** Pro Team eine Untergruppe mit eigenen Variablen und Protected Environments.
    Der Orchestrator gehoert dem Plattform-Team.
  * **Last begrenzen:** Mit `resource_group` oder zeitlich gestaffelten Laeufen verhindern,
    dass 30 Maven-Builds gleichzeitig laufen. Ein Kubernetes-Runner mit Autoscaling hilft (Block 4).
  * **Template-Updates:** Neue Template-Version = neuer Tag. Die Teams uebernehmen sie, indem sie
    `ref` aendern. Mit **Renovate** entstehen dafuer automatisch Merge Requests in allen Repos
    (`ref: v1.0.0` -> `v1.1.0`).
  * **Release-Stand bauen:** Statt `branch: main` den letzten Release-Tag jeder App verwenden,
    damit kein halbfertiger Stand deployed wird.
  * **Deploy:** Zuerst nach dev, prod mit `when: manual`, spaeter automatisch nach einem Smoke-Test.
  * **Aufraeumen:** Cleanup Policy in der Container Registry, sonst entstehen jeden Monat 30 neue Images.

## Best Practices

  * Template **versioniert** einbinden (`ref: v1.0.0`), nicht auf `main`
  * Rebuild mit `--pull` und ohne Layer-Cache, damit neue Base-Images wirklich ankommen
  * Image-Tag mit **Datum** und Commit, nie nur `latest`
  * `strategy: depend`, damit der Orchestrator den Status der Apps sieht
  * Eine rote App darf die anderen nicht stoppen: keine `needs` zwischen den App-Jobs
  * Der Schedule gehoert einem **Service-Account**, nicht einer Person

## Zusammenfassung

| Aufgabe | Mittel |
|---------|--------|
| Logik einmal pflegen | Template-Projekt, `include: project:` mit `ref:` |
| Apps parametrieren | `spec: inputs:` |
| Pipelines in anderen Projekten starten | `trigger: project:` |
| Auf das Ergebnis warten | `strategy: depend` |
| Aus einem Job viele machen | `parallel: matrix:` |
| Einmal im Monat starten | Pipeline schedule mit Cron `0 3 1 * *` |
| Aufraeumen/Report trotz Fehler | `when: always` |

## Aufraeumen

Den Schedule in `rebuild-all` loeschen oder deaktivieren, sonst laeuft er jeden Monat weiter.
Die Projekte koennen bleiben.
