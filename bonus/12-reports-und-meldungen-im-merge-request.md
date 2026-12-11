# Reports, Links und Meldungen im Merge Request

![Reports, Links und Meldungen im Merge Request](bilder/mr-reports-und-meldungen.svg)

## Hintergrund

Ein Job kann mehr liefern als "gruen" oder "rot". Es gibt vier Wege, wie ein Ergebnis
im Merge Request (MR) sichtbar wird, und zwei Wege, wie GitLab jemanden benachrichtigt.

| Weg | Keyword / Einstellung | Tier |
|-----|-----------------------|------|
| Test-Widget | `artifacts: reports: junit:` | Free |
| Code-Quality-Widget | `artifacts: reports: codequality:` | Free (Tab "Reports") |
| Link auf eine Datei (z.B. HTML-Bericht) | `artifacts: expose_as:` | Free |
| Metrics-Widget | `artifacts: reports: metrics:` | Premium, Ultimate |
| Kommentar im MR-Verlauf | API-Aufruf aus dem Job | Free |
| To-Do-Eintrag "Build failed" | Auto-merge am MR setzen | Free |
| E-Mail, Slack, Teams, Webhook | Settings > Integrations | Free |

Die JUnit- und Coverage-Variante mit Bug und Fix steht in
[Unit Tests im Merge Request](05-unit-tests-im-merge-request.md). Diese Seite zeigt den Rest.

## Wichtig: Merge-Request-Pipeline

Die Widgets vergleichen den Stand des Feature-Branches mit dem Ziel-Branch. Dafuer braucht
GitLab auf **beiden Seiten** eine Pipeline. Mit diesen Regeln laeuft eine Pipeline im MR
und eine auf main:

```
workflow:
  rules:
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
    - if: $CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH
```

Ohne Pipeline auf main gibt es nichts zu vergleichen.

## Schritt 1: Projekt anlegen

```
1. https://gitlab.com einloggen als training.tn<X>

2. New project -> Create blank project
   - Project name: mr-reports-<dein-name>
   - Visibility: Private
   - Haken bei "Initialize repository with a README" setzen

3. Create project
```

## Schritt 2: Pipeline mit vier Reports

```
Code -> Repository -> New file -> Dateiname: .gitlab-ci.yml
```

```
# .gitlab-ci.yml
stages:
  - test
  - report

variables:
  DEMO_FEHLER: "0"

workflow:
  rules:
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
    - if: $CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH

tests:
  stage: test
  image: alpine:3.20
  script:
    - |
      if [ "$DEMO_FEHLER" = "1" ]; then
        FEHLER='<failure message="erwartet 4, bekommen 5">add(2,2) lieferte 5</failure>'
        N=1
      else
        FEHLER=''
        N=0
      fi
      cat > report.xml <<XML
      <?xml version="1.0" encoding="UTF-8"?>
      <testsuite name="rechner" tests="2" failures="$N">
        <testcase classname="rechner" name="test_add">$FEHLER</testcase>
        <testcase classname="rechner" name="test_sub"/>
      </testsuite>
      XML
    - cat report.xml
    - test "$N" = "0"
  artifacts:
    when: always
    reports:
      junit: report.xml

qualitaet:
  stage: test
  image: alpine:3.20
  script:
    - |
      cat > gl-code-quality-report.json <<JSON
      [
        {
          "description": "README.md: Ueberschrift fehlt",
          "check_name": "demo-regel",
          "fingerprint": "demo-regel-readme-1",
          "severity": "minor",
          "location": { "path": "README.md", "lines": { "begin": 1 } }
        }
      ]
      JSON
  artifacts:
    when: always
    reports:
      codequality: gl-code-quality-report.json

bericht:
  stage: test
  image: alpine:3.20
  script:
    - echo "<h1>Testbericht Pipeline $CI_PIPELINE_ID</h1>" > bericht.html
  artifacts:
    expose_as: "Testbericht"
    paths:
      - bericht.html

metriken:
  stage: test
  image: alpine:3.20
  script:
    - echo "build_dauer_sekunden 42" > metrics.txt
  artifacts:
    reports:
      metrics: metrics.txt
```

Commit auf **main**. Die Pipeline muss gruen werden (ca. 1 Minute).

Was die Jobs machen: Sie erzeugen die Report-Dateien von Hand. In einem echten Projekt
schreibt das Test-Tool bzw. der Linter die Datei (z.B. `pytest --junitxml=report.xml`,
`eslint -f gitlab`, `golangci-lint --out-format code-climate`).

Wichtig beim Code-Quality-Report:

| Feld | Bedeutung |
|------|-----------|
| `fingerprint` | Identitaet des Findings. Gleicher Fingerprint = gleiches Finding. Ein anderer Fingerprint zaehlt als "neu" und das alte als "fixed" |
| `location.path` | Pfad relativ zum Repo-Root |
| `severity` | `info`, `minor`, `major`, `critical` oder `blocker` |

## Schritt 3: Feature-Branch mit Fehler und Merge Request

```
1. Datei .gitlab-ci.yml oeffnen -> Edit -> Edit single file

2. Zeile aendern:
   VORHER:  DEMO_FEHLER: "0"
   NACHHER: DEMO_FEHLER: "1"

3. Commit changes:
   - Haken bei "Create a new branch"
   - Branch name: feature/fehler
   - Commit changes

4. Create merge request -> Create merge request
```

## Schritt 4: Was im MR zu sehen ist (getestet auf gitlab.com Free)

Nach ca. 1 Minute ist die Pipeline rot (der Job `tests` ist absichtlich fehlgeschlagen).

Im MR unter der Beschreibung:

```
Merge request pipeline #... failed
View exposed artifact                      <- aufklappen: Link "Testbericht"
Code Quality scans found 1 ...             <- View report
Test summary: 1 failed, 2 total tests      <- Full report / View report
Metrics report scanning detected no new changes
```

Details:

1. **Test summary**: "View report" oeffnet den Tab **Reports** (`.../reports/test-summary`).
   Dort steht `test_add` mit rotem Symbol und dem Badge "New". "View details" zeigt die
   Fehlermeldung aus dem XML.
2. **Code Quality**: im Tab Reports unter "Code quality" mit Datei, Zeile und Schweregrad.
   Auf Free gibt es die Liste im MR, aber **keine Markierung im Diff** (Tab Changes).
3. **Exposed artifact**: aufklappen, auf "Testbericht" klicken, `bericht.html` oeffnet sich.
   Ein Link pro Job, maximal 10 Jobs pro MR, keine Wildcards im Pfad.
4. **Metrics**: auf Free steht nur "no new changes". Die Datei wird ignoriert, es erscheint
   keine Fehlermeldung. Das ist eine Premium-Funktion.

## Schritt 5: Kommentar im MR-Verlauf

Ein Job kann selbst einen Kommentar schreiben (Verlauf unter "Activity"). Der Token
`CI_JOB_TOKEN` darf das nicht, deshalb braucht man einen **Project Access Token**.

```
1. Settings -> Access tokens -> Add new token
   - Token name: mr-kommentar
   - Role: Reporter
   - Scope: api
   - Create project access token -> Wert kopieren

2. Settings -> CI/CD -> Variables -> Add variable
   - Key: MR_TOKEN
   - Value: (der kopierte Token)
   - Haken bei "Mask variable"
```

Neuer Job in der `.gitlab-ci.yml` (auf dem Branch feature/fehler):

```
mr-kommentar:
  stage: report
  image: alpine:3.20
  rules:
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
      when: always
  script:
    - apk add --no-cache curl > /dev/null
    - |
      curl --fail --silent --request POST \
        --header "PRIVATE-TOKEN: $MR_TOKEN" \
        --data-urlencode "body=Pipeline $CI_PIPELINE_ID ist durch. Details: $CI_PIPELINE_URL" \
        "$CI_API_V4_URL/projects/$CI_PROJECT_ID/merge_requests/$CI_MERGE_REQUEST_IID/notes" > /dev/null
```

`when: always` sorgt dafuer, dass der Kommentar auch kommt, wenn `tests` rot ist.
Ohne diese Zeile wird die Stage `report` uebersprungen.

Ergebnis im MR unter Activity:

```
Pipeline 3185463136 ist durch. Details: https://gitlab.com/.../pipelines/3185463136
```

Der Kommentar erscheint unter dem Namen des Token-Besitzers (beim Project Access Token ein
Bot-User). Jede neue Pipeline schreibt einen **neuen** Kommentar. Nur ein bestehender
Kommentar laesst sich per `PUT .../notes/<id>` aendern, das braucht man aber selten.

## Schritt 6: Meldung in GitLab (To-Do-Liste)

```
1. Im MR den Button "Set to auto-merge" klicken (waehrend die Pipeline laeuft)

2. Pipeline wird rot

3. Oben rechts das Haekchen-Symbol (To-Do-Liste) zeigt eine neue Zahl
   Eintrag: "Build failed" fuer den MR
```

Die Meldung geht an die Person, die Auto-merge gesetzt hat. Das ist die einzige
eingebaute In-App-Meldung fuer eine fehlgeschlagene Pipeline. Ohne Auto-merge gibt es
den To-Do-Eintrag nicht.

## Schritt 7: E-Mail, Slack, Teams, Webhook

Nicht auf gitlab.com ausprobiert (braucht Zugriff auf Postfach bzw. Slack), nur nach Doku:

| Was | Wo | Tier |
|-----|----|------|
| E-Mail an den Pipeline-Ersteller | Profilbild -> Preferences -> Notifications. Level "Watch" meldet Failed und Successful, bei "Custom" auch "Fixed pipeline". Pro Projekt einstellbar | Free |
| E-Mail an eine Liste von Adressen | Projekt -> Settings -> Integrations -> Pipeline status emails. Optionen: nur fehlgeschlagene, nur bei Statuswechsel, Branch-Auswahl | Free |
| Slack | Settings -> Integrations -> GitLab for Slack app (Installation ueber den Slack Marketplace). Optionen "Notify only broken pipelines" und "Notify only when pipeline status changes" | Free |
| Microsoft Teams | Settings -> Integrations -> Microsoft Teams notifications (Power-Automate-Workflow-URL) | Free |
| Eigenes System | Settings -> Webhooks, Trigger "Pipeline events" | Free (Gruppen-Webhooks: Premium) |

Hinweis: Die alte Integration "Slack notifications" ist deprecated, die neue Slack-App
ersetzt sie.

## Was es erst mit Premium oder Ultimate gibt

Nicht getestet, hier nur Screenshots und Beschreibung aus der GitLab-Doku:

| Funktion | Tier | Bild in der GitLab-Doku |
|----------|------|-------------------------|
| Code Quality in der Pipeline-Detailansicht | Premium | https://docs.gitlab.com/ci/testing/img/code_quality_pipeline_details_view_v18_2.png |
| Code Quality als Markierung im Diff (Tab Changes) | Ultimate | https://docs.gitlab.com/ci/testing/img/code_quality_changes_view_v18_2.png |
| Metrics-Widget im MR | Premium | https://docs.gitlab.com/ci/testing/img/metrics_report_v18_3.png |
| Security-Widgets (SAST, Dependency Scanning, Container Scanning, DAST, Secret Detection) | Ultimate | https://docs.gitlab.com/user/application_security/ |
| Browser Performance, Load Performance | Premium | https://docs.gitlab.com/ci/testing/browser_performance_testing/ |

Doku zu den Keywords: https://docs.gitlab.com/ci/yaml/artifacts_reports/

Wer ohne Premium ein Dashboard braucht, kann die Daten selbst als Kommentar (Schritt 5)
oder als exposed artifact (HTML-Bericht) in den MR bringen.

## Zusammenfassung

| Was | Sichtbar im MR auf Free |
|-----|-------------------------|
| JUnit-Report | ja, Test summary mit "New"-Badge |
| Code Quality | ja, im Tab Reports, nicht im Diff |
| Datei als Link (`expose_as`) | ja, "View exposed artifact" |
| Metrics | nein, nur "no new changes" |
| Kommentar aus dem Job | ja, mit Project Access Token |
| To-Do "Build failed" | ja, nur mit Auto-merge |
| E-Mail, Slack, Teams, Webhook | ja (nach Doku) |

## Aufraeumen

```
Settings -> General -> Advanced -> Delete project
```
