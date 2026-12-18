# Annotations: Links am Job anzeigen

## Hintergrund

Mit `artifacts: reports: annotations:` haengt ein Job externe Links an sich selbst, zum Beispiel
auf die Pipeline, den Commit, einen Bericht oder ein Dashboard. Die Links stehen danach auf der
**Job-Seite** (Build > Jobs > Job anklicken), nicht im Log, nicht in der Pipeline-Uebersicht und
nicht im Merge Request.

Die Datei muss ein JSON-Objekt sein: Abschnittsname, darunter eine Liste mit `external_link`.

```
{
  "Abschnittsname": [
    {"external_link": {"label": "Text am Link", "url": "https://example.com"}}
  ]
}
```

## Schritt 1: Projekt anlegen

```
1. https://gitlab.com einloggen als training.tn<X>

2. New project -> Create blank project
   - Project name: annotations-<dein-name>
   - Visibility: Private
   - Haken bei "Initialize repository with a README" setzen

3. Create project
```

## Schritt 2: Pipeline mit Annotations

```
Code -> Repository -> New file -> Dateiname: .gitlab-ci.yml
```

```
# .gitlab-ci.yml
stages:
  - build

build:
  stage: build
  script:
    - echo "Baue Version $CI_COMMIT_SHORT_SHA"
    - |
      cat > annotations.json <<JSON
      {
        "Links zum Build": [
          {"external_link": {"label": "Pipeline", "url": "$CI_PIPELINE_URL"}},
          {"external_link": {"label": "Commit", "url": "$CI_PROJECT_URL/-/commit/$CI_COMMIT_SHA"}}
        ],
        "Doku": [
          {"external_link": {"label": "GitLab CI Referenz", "url": "https://docs.gitlab.com/ci/yaml/"}}
        ]
      }
      JSON
    - cat annotations.json
  artifacts:
    reports:
      annotations: annotations.json
```

Commit changes. Die Variablen `$CI_PIPELINE_URL` und `$CI_COMMIT_SHA` setzt GitLab, die Links
sind also pro Lauf verschieden.

## Schritt 3: Links auf der Job-Seite ansehen

```
Build -> Jobs -> Job "build" anklicken
```

Auf der Job-Seite erscheinen die Abschnitte "Links zum Build" und "Doku" mit den drei Links
(Seitenleiste bzw. Bereich neben dem Log, je nach Version). Link "Commit" anklicken: er fuehrt
zum Commit dieses Laufs.

Im Log steht am Ende die ausgegebene JSON-Datei, im Abschnitt "Job artifacts" gibt es die Datei
nicht als Download: GitLab speichert sie als Report (`gl-annotations.json.gz`).

## Schritt 4: Fehlerfall, Datei ist kein JSON-Objekt

Ersetze im Job den `cat > annotations.json`-Block durch eine Liste:

```
    - |
      echo '[{"external_link":{"label":"X","url":"https://example.com"}}]' > annotations.json
```

Der Job wird **rot**, obwohl das Skript durchlaeuft. Im Log steht:

```
WARNING: Uploading artifacts as "annotations" to coordinator... POST https://.../artifacts: 400 Bad Request (Annotations files must be a JSON object)
FATAL: upload failed with no response from coordinator
ERROR: Job failed: exit code 1
```

## Schritt 5: Fehlerfall, kaputtes JSON

```
    - |
      echo '{"Links": [ {kaputt' > annotations.json
```

Gleiches Bild: Upload scheitert mit `400 Bad Request (unexpected character ...)`, der Job ist
rot. Wegen der Wiederholungen dauert es einige Sekunden. Fazit: eine fehlerhafte Annotations-Datei
bricht den Job ab, auch wenn alle Befehle in `script` gruen waren.

Stelle danach die korrekte Version aus Schritt 2 wieder her.

## Hinweise

- Das alte Beispiel mit `{"links":[{"external_link":...}]}` in
  [Versteckte Features](14-versteckte-ui-features.md) ist gueltig: `links` ist dort der Abschnittsname.
- Annotations liegen am Job, nicht am MR. Fuer Links im MR siehe `expose_as` in
  [Reports, Links und Meldungen im Merge Request](12-reports-und-meldungen-im-merge-request.md).

## Aufraeumen

```
Settings -> General -> Advanced -> Delete project
```
