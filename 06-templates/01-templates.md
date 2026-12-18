# Templates: wiederverwenden und versionieren

![Templates: einmal schreiben, mit Tag festlegen](bilder/templates-und-versionen.svg)

## Ziel

  * Wiederkehrende Job-Teile in ein **Job-Template** auslagern (`extends`)
  * Templates in ein **eigenes Projekt** legen und per `include` nutzen
  * Templates **versionieren** (Tags) und sehen, warum man Versionen festlegt
  * Ein Template testen und parametrieren (`inputs`)

## Hintergrund (Walkthrough)

Wenn mehrere Projekte oder Jobs dasselbe tun (Deploy, Benachrichtigung, Build-Schritte),
kopiert man nicht, sondern schreibt es **einmal** und nutzt es ueberall.

| Baustein | Was ist das? | Schluesselwort |
|----------|--------------|----------------|
| Job-Template | Ein "versteckter" Job (Name beginnt mit `.`), der nie selbst laeuft | `.name:` und `extends:` |
| Pipeline-Template | Eine Datei mit Jobs, die in andere Pipelines eingebunden wird | `include:` |
| Versionierung | Festlegen, welcher Stand des Templates verwendet wird | `ref:` (Tag, Branch oder Commit) |
| Parameter | Werte, die der Nutzer beim Einbinden setzt | `spec: inputs:` |

Formen von `include`:

| Variante | Quelle | In dieser Uebung |
|----------|--------|------------------|
| `local:` | Datei im selben Projekt | ja (im Template-Projekt) |
| `project:` | Datei in einem anderen GitLab-Projekt | **ja, Kern der Uebung** |
| `template:` | Von GitLab mitgelieferte Vorlagen | nur erwaehnt |
| `remote:` | Datei per URL | nur erwaehnt |

Merke: Wer ein Template aus einem anderen Projekt einbindet und **keine** Version festlegt,
bekommt immer den neuesten Stand. Aendert jemand das Template, kann das **alle** Nutzer
ueber Nacht kaputt machen. Darum: immer auf einen **Tag** festlegen.

## Voraussetzung

  * Projekt `pipeline-training` aus Block 2

## Schritt 1: Job-Template im selben Projekt (extends)

  * **Build** -> **Pipeline editor**, Inhalt ersetzen:

```
stages:
  - build

.basis:
  image: alpine:3.20
  before_script:
    - echo "Vorbereitung aus dem Template"
  variables:
    UMGEBUNG: "dev"

job-a:
  stage: build
  extends: .basis
  script:
    - echo "Job A laeuft in $UMGEBUNG"

job-b:
  stage: build
  extends: .basis
  variables:
    UMGEBUNG: "prod"
  script:
    - echo "Job B laeuft in $UMGEBUNG"
```

  * Committen und beide Job-Logs ansehen

**Erwartet:**

```
Job A:  Vorbereitung aus dem Template / Job A laeuft in dev
Job B:  Vorbereitung aus dem Template / Job B laeuft in prod
```

  * `.basis` laeuft nie selbst (Punkt am Anfang = versteckt)
  * `job-a` und `job-b` erben `image`, `before_script` und `variables`
  * `job-b` ueberschreibt nur `UMGEBUNG`, der Rest bleibt

## Schritt 2: Template-Projekt anlegen

  * Neues Projekt anlegen: **+** -> **New project/repository** -> **Create blank project** (besser: Pipeline Editor verwenden)

```
Project name:           ci-templates
Visibility Level:       Public
Initialize repository
with a README:          angehakt
```

  * Im Projekt: **+** (neben dem Branch-Namen) -> **New file**
  * Dateiname `templates/deploy.yml`, Inhalt:

```
.deploy:
  image: alpine:3.20
  variables:
    DEPLOY_TARGET: "dev"
  script:
    - echo "Deploy-Template v1.0.0"
    - echo "Ziel = $DEPLOY_TARGET"
```

  * Committen auf `main`

### Das Template testen

Ein Template, das niemand testet, faellt erst in den Projekten der Nutzer auf. Darum bekommt
das Template-Projekt eine eigene kleine Pipeline.

  * Neue Datei `.gitlab-ci.yml` im Hauptverzeichnis des Template-Projekts:

```
# Test des Templates im Template-Projekt selbst
include:
  - local: templates/deploy.yml

stages:
  - test

test-deploy-template:
  stage: test
  extends: .deploy
```

  * Committen. Die Pipeline laeuft und wird gruen. Damit ist bewiesen, dass das Template
    syntaktisch gueltig ist und laeuft.
  * Zusaetzlich zeigt der Pipeline Editor im Reiter **Validate** Fehler vor dem Commit.

## Schritt 3: Version festlegen (Tag)

  * **Code** -> **Tags** -> **New tag**
  * Tag name: `v1.0.0`, Create from: `main`, **Create tag**

## Schritt 4: Template im Projekt nutzen (include)

  * Zurueck im Projekt `pipeline-training`: **Build** -> **Pipeline editor**, Inhalt ersetzen
    (`<DEIN-BENUTZERNAME>` durch deinen GitLab-Benutzernamen ersetzen, z.B. `training.tn5`):

```
include:
  - project: '<DEIN-BENUTZERNAME>/ci-templates'
    ref: v1.0.0
    file: '/templates/deploy.yml'

stages:
  - deploy

deploy-dev:
  stage: deploy
  extends: .deploy

deploy-prod:
  stage: deploy
  extends: .deploy
  variables:
    DEPLOY_TARGET: "prod"
```

  * Committen und die Logs ansehen

**Erwartet:**

```
deploy-dev:   Deploy-Template v1.0.0 / Ziel = dev
deploy-prod:  Deploy-Template v1.0.0 / Ziel = prod
```

Im Pipeline Editor zeigt der Reiter **Full configuration** die zusammengesetzte Konfiguration:
Dort siehst du, wie GitLab Template und Projektdatei zusammenfuegt.

## Schritt 5: Das Template aendert sich, wir bleiben stabil

  * Im Projekt `ci-templates`: `templates/deploy.yml` bearbeiten und committen:

```
.deploy:
  image: alpine:3.20
  variables:
    DEPLOY_TARGET: "dev"
  script:
    - echo "Deploy-Template v1.1.0"
    - echo "Ziel = $DEPLOY_TARGET"
  after_script:
    - echo "Aufraeumen nach dem Deploy"
```

  * Neue Datei `templates/notify.yml` anlegen (mit Parameter):

```
spec:
  inputs:
    nachricht:
      default: "Hallo"
---
notify-job:
  image: alpine:3.20
  stage: deploy
  script:
    - echo "$[[ inputs.nachricht ]]"
```

  * Die Testpipeline im Template-Projekt ergaenzen (`.gitlab-ci.yml`):

```
include:
  - local: templates/deploy.yml
  - local: templates/notify.yml

stages:
  - test
  - deploy

test-deploy-template:
  stage: test
  extends: .deploy
```

  * Committen, warten bis die Testpipeline gruen ist, dann **Tag `v1.1.0`** erzeugen (wie in Schritt 3)

**Beobachtung 1:** Starte im Projekt `pipeline-training` die Pipeline erneut (**New pipeline**).
Sie nutzt weiter `ref: v1.0.0`. Im Log steht **unveraendert** `Deploy-Template v1.0.0`.
Das Projekt ist von der Aenderung nicht betroffen. Genau das bringt das Festlegen auf einen Tag.

**Beobachtung 2:** Wechsle im Projekt auf die neue Version:

```
include:
  - project: '<DEIN-BENUTZERNAME>/ci-templates'
    ref: v1.1.0
    file: '/templates/deploy.yml'
  - project: '<DEIN-BENUTZERNAME>/ci-templates'
    ref: v1.1.0
    file: '/templates/notify.yml'
    inputs:
      nachricht: "Pipeline fertig"

stages:
  - deploy

deploy-dev:
  stage: deploy
  extends: .deploy

deploy-prod:
  stage: deploy
  extends: .deploy
  variables:
    DEPLOY_TARGET: "prod"
```

**Erwartet:**

```
deploy-dev:   Deploy-Template v1.1.0 / Ziel = dev / Aufraeumen nach dem Deploy
deploy-prod:  Deploy-Template v1.1.0 / Ziel = prod / Aufraeumen nach dem Deploy
notify-job:   Pipeline fertig
```

  * Die neue Version wird **bewusst** uebernommen, indem man `ref` aendert
  * `inputs` setzt den Wert beim Einbinden. Ohne `inputs:` waere es der Standardwert `Hallo`

## Best Practices

  * Templates in einem **eigenen Projekt** pflegen, nicht in jedem Projekt kopieren
  * Immer auf einen **Tag** festlegen (`ref: v1.0.0`), nicht auf `main`
  * Versionen nach **Semantic Versioning** vergeben (`v1.0.0`, `v1.1.0`, `v2.0.0` bei Bruechen)
  * Jedes Template hat eine **Testpipeline** im Template-Projekt
  * Erst auf einem Branch testen, danach taggen
  * Kleine, einzelne Dateien statt einer riesigen (`deploy.yml`, `notify.yml`)
  * Parameter ueber `inputs` mit sinnvollen Standardwerten

## Zusammenfassung

| Aufgabe | Mittel |
|---------|--------|
| Teil eines Jobs wiederverwenden | `.name:` + `extends:` |
| Jobs aus einem anderen Projekt nutzen | `include: project:, ref:, file:` |
| Stand des Templates festlegen | `ref: v1.0.0` (Tag) |
| Template pruefen | Testpipeline im Template-Projekt, Reiter **Validate** |
| Template parametrieren | `spec: inputs:` und `inputs:` beim `include` |

Als Ausblick: **CI/CD Components** sind die neuere Form, Templates in einem Katalog zu veroeffentlichen
(`include: component:`). Das Prinzip ist dasselbe, wir gehen hier nicht weiter darauf ein.

## Aufraeumen

Nichts zu tun. Die Projekte `ci-templates` und `pipeline-training` koennen bleiben.
