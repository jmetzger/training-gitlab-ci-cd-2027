# Versteckte Features: Was wird wann in der Oberflaeche sichtbar?

## Hintergrund

Viele Buttons, Tabs und Anzeigen in GitLab erscheinen erst, wenn die `.gitlab-ci.yml` das
passende Schluesselwort enthaelt. Diese Uebung loest die wichtigsten davon mit **einem Projekt** aus.

## Schritt 1: Projekt anlegen

```
New project -> Create blank project
  - Project name: ui-features-<dein-name>
  - Visibility: Private
  - "Initialize repository with a README" anhaken
```

## Schritt 2: Downstream-Pipeline anlegen

```
# child.yml
child-job:
  image: alpine:3.20
  script:
    - echo "Ich laufe in der Downstream-Pipeline"
  rules:
    - if: $CI_PIPELINE_SOURCE == "parent_pipeline"
```

## Schritt 3: Pipeline anlegen

```
# .gitlab-ci.yml
spec:
  inputs:
    zielumgebung:
      description: "Wohin soll deployt werden?"
      default: "test"
      options: ["test", "stage"]
---
stages:
  - build
  - test
  - deploy

default:
  image: alpine:3.20

variables:
  BEGRUESSUNG:
    value: "Hallo"
    description: "Text, den der Build ausgibt"
    options: ["Hallo", "Moin", "Servus"]
  DEMO_FINDING: "alt"

workflow:
  rules:
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
    - if: $CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH

build:
  stage: build
  script:
    - echo -e "\e[0Ksection_start:$(date +%s):details[collapsed=true]\r\e[0KDetails zum Build"
    - echo "$BEGRUESSUNG aus dem Build"
    - env | grep ^CI_COMMIT
    - echo -e "\e[0Ksection_end:$(date +%s):details\r\e[0K"
    - mkdir -p dist
    - echo "<h1>Bericht</h1>" > dist/bericht.html
    - |
      echo '{"links":[{"external_link":{"label":"Doku zum Build","url":"https://docs.gitlab.com/ci/"}}]}' > annotations.json
  artifacts:
    paths:
      - dist/
    expose_as: "Build Bericht"
    reports:
      annotations: annotations.json

unit-test:
  stage: test
  needs: [build]
  script:
    - |
      cat > report.xml <<XML
      <?xml version="1.0" encoding="UTF-8"?>
      <testsuite name="rechner" tests="2" failures="0">
        <testcase classname="rechner" name="test_add"/>
        <testcase classname="rechner" name="test_sub"/>
      </testsuite>
      XML
    - printf 'def add(a, b):\n    return a + b\n' > rechner.py
    - |
      cat > coverage.xml <<XML
      <?xml version="1.0" ?>
      <coverage line-rate="0.5" version="1">
        <sources><source>$CI_PROJECT_DIR</source></sources>
        <packages><package name="."><classes>
          <class name="rechner" filename="rechner.py" line-rate="0.5">
            <lines><line number="1" hits="1"/><line number="2" hits="0"/></lines>
          </class>
        </classes></package></packages>
      </coverage>
      XML
    - |
      cat > codequality.json <<JSON
      [{"description":"Demo-Finding $DEMO_FINDING","check_name":"demo","fingerprint":"demo-$DEMO_FINDING",
        "severity":"minor","location":{"path":"README.md","lines":{"begin":1}}}]
      JSON
    - echo "TOTAL Coverage 50%"
  coverage: '/TOTAL Coverage (\d+)%/'
  artifacts:
    reports:
      junit: report.xml
      codequality: codequality.json
      coverage_report:
        coverage_format: cobertura
        path: coverage.xml

parallel-test:
  stage: test
  needs: [build]
  parallel:
    matrix:
      - VERSION: ["17", "21"]
  script:
    - echo "Java $VERSION"

downstream:
  stage: test
  needs: [build]
  trigger:
    include: child.yml
    strategy: depend

deploy-test:
  stage: deploy
  needs: [unit-test]
  script:
    - echo "Deploy nach $[[ inputs.zielumgebung ]]"
  environment:
    name: $[[ inputs.zielumgebung ]]
    url: https://example.com
    on_stop: stop-test

stop-test:
  stage: deploy
  needs: [deploy-test]
  script:
    - echo "Umgebung abbauen"
  environment:
    name: $[[ inputs.zielumgebung ]]
    action: stop
  rules:
    - when: manual
      allow_failure: true

deploy-prod:
  stage: deploy
  needs: [unit-test]
  script:
    - echo "Deploy nach prod"
  when: manual
  manual_confirmation: "Wirklich nach Produktion deployen?"

aufraeumen-spaeter:
  stage: deploy
  needs: [unit-test]
  script:
    - echo "spaeter"
  when: delayed
  start_in: 2 hours

release:
  stage: deploy
  needs: [unit-test]
  image: registry.gitlab.com/gitlab-org/cli:latest
  script:
    - echo "Release anlegen"
  release:
    tag_name: demo-$CI_PIPELINE_IID
    description: "Demo-Release"
  rules:
    - if: $CI_PIPELINE_SOURCE != "merge_request_event"
```

Nach dem Commit laufen die Jobs durch. Die Pipeline steht danach auf "Delayed", weil
`aufraeumen-spaeter` erst nach 2 Stunden startet. Schau dir den Countdown an (Build -> Jobs)
und starte den Job dann mit dem Play-Button, damit die Pipeline fertig wird.

### Verzoegerter Job

![Verzoegerter Job](bilder/ui-job-delayed-jobliste.png)

## Schritt 4: In der Pipeline ansehen

```
Build -> Pipelines -> Pipeline anklicken
```

| Ausgeloest durch | Wo schauen |
|------------------|-----------|
| `needs` | Graph: Gruppierung "Job dependencies", Schalter "Show dependencies" |
| `parallel: matrix` | Graph: parallel-test als Gruppe mit 17 und 21 |
| `trigger` | Graph: Downstream-Pipeline rechts neben dem Job downstream |
| `artifacts: reports: junit` | Tab "Tests" (2 Tests) |
| `section_start` / `section_end` | Job build: Abschnitt "Details zum Build" auf- und zuklappen |
| `artifacts: reports: annotations` | Job build: Link "Doku zum Build" |
| `artifacts: paths` | Job build: "Download" und "Browse" |
| `coverage` | Job unit-test: 50 % |
| `when: manual` | deploy-prod: Play-Button |
| `manual_confirmation` | Rueckfrage beim Start von deploy-prod |
| `when: delayed` | aufraeumen-spaeter: Countdown, sofort starten oder abbrechen |

### Job dependencies und Show dependencies

![Job dependencies und Show dependencies](bilder/ui-pipeline-needs.png)

### Tab Tests

![Tab Tests](bilder/ui-pipeline-tests.png)

### Job build: Artefakte und External links

![Job build: Artefakte und External links](bilder/ui-job-build.png)

### Job build: aufklappbarer Abschnitt

![Job build: aufklappbarer Abschnitt](bilder/ui-job-build-log-aufgeklappt.png)

### Rueckfrage bei manual_confirmation

![Rueckfrage bei manual_confirmation](bilder/ui-job-manual.png)

## Schritt 5: Im Merge Request ansehen

```
1. .gitlab-ci.yml bearbeiten: DEMO_FINDING: "alt" auf "neu" aendern
2. Commit in neuen Branch "feature", Merge Request noch nicht anlegen
3. Im Branch "feature" die neue Datei rechner.py anlegen (Inhalt unten)
4. Merge Request von "feature" nach "main" anlegen
5. In der Merge-Request-Pipeline aufraeumen-spaeter mit Play starten und warten, bis sie durch ist
```

```
# rechner.py
def add(a, b):
    return a + b
```

Solange die Pipeline noch auf den verzoegerten Job wartet, fehlen im Merge Request
das Code-Quality-Widget und der Link "Build Bericht".

| Ausgeloest durch | Was erscheint |
|------------------|---------------|
| `junit` | Widget mit dem Testergebnis |
| `codequality` | "Code Quality scans found 1 new finding and 1 fixed finding", Tab "Reports" |
| `expose_as` | "View exposed artifact", aufgeklappt der Link "Build Bericht" |
| `environment: url` | Button "View app" |
| `coverage_report` | Tab "Changes": getestete Zeilen markiert (gruen = getestet, rot = nicht getestet, nur bei Dateien im Diff) |

### Widgets im Merge Request

![Widgets im Merge Request](bilder/ui-mr-widgets.png)

### Tab Reports

![Tab Reports](bilder/ui-mr-reports.png)

### Coverage-Markierung im Diff

![Coverage-Markierung im Diff](bilder/ui-mr-diff-coverage-ohne-tooltip.png)

## Schritt 6: An anderen Stellen ansehen

| Ausgeloest durch | Wo schauen |
|------------------|-----------|
| `environment` | Operate -> Environments: Eintrag "test" |
| `on_stop` | dort: roter Stop-Button |
| `variables` mit `description` / `options` | Build -> Pipelines -> New pipeline: Dropdown BEGRUESSUNG |
| `spec: inputs` | ebenda: Auswahl zielumgebung |
| `release` | Deploy -> Releases: demo-1 |

### Environments

![Environments](bilder/ui-environments.png)

### New pipeline mit inputs und Variablen

![New pipeline mit inputs und Variablen](bilder/ui-new-pipeline.png)

### Releases

![Releases](bilder/ui-releases.png)

## Aufraeumen

```
Settings -> General -> Advanced -> Delete project
```

## Weitere finden

  * [CI/CD YAML syntax reference](https://docs.gitlab.com/ci/yaml/)
  * [CI/CD artifacts reports types](https://docs.gitlab.com/ci/yaml/artifacts_reports/)
