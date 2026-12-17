# Rules: Wann laeuft ein Job?

## Ziel

  * Jobs nur unter bestimmten Bedingungen ausfuehren (`rules`)
  * Einen Job manuell freigeben (`when: manual`)
  * Jobs nur starten, wenn bestimmte Dateien geaendert wurden (`changes`)

## Voraussetzung

  * Projekt `pipeline-training` aus Block 2

## Hintergrund

  * Ohne `rules` laeuft jeder Job bei jeder Pipeline
  * `rules` ist eine Liste von Bedingungen. Die **erste** passende Regel gilt.
    Passt keine, laeuft der Job **nicht**
  * Wichtige Bausteine:

| Baustein | Bedeutung |
|----------|-----------|
| `if:` | Ausdruck mit Variablen, z.B. `$CI_COMMIT_BRANCH == "main"` |
| `when: manual` | Job wartet auf einen Klick |
| `changes:` | Job laeuft nur, wenn bestimmte Dateien geaendert wurden |

`only:` und `except:` sind aeltere Schreibweisen und werden nicht mehr empfohlen. Wir nutzen `rules`.

![Wie GitLab rules auswertet](bilder/07-rules-auswertung.svg)

## Schritt 1: Pipeline-Datei

  * **Build** -> **Pipeline editor**, Inhalt ersetzen:

```
stages:
  - test
  - deploy

test-job:
  stage: test
  script:
    - echo "Laeuft immer"

deploy-review:
  stage: deploy
  script:
    - echo "Review-Deploy fuer Branch $CI_COMMIT_BRANCH"
  rules:
    - if: $CI_COMMIT_BRANCH && $CI_COMMIT_BRANCH != $CI_DEFAULT_BRANCH

deploy-prod:
  stage: deploy
  script:
    - echo "Produktiv-Deploy"
  rules:
    - if: $CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH
      when: manual

docs-job:
  stage: test
  script:
    - echo "Docs wurden geaendert"
  rules:
    - changes:
        paths:
          - docs/**/*
        compare_to: refs/heads/main
```

  * Committen auf **main**

## Schritt 2: Verhalten auf dem Default-Branch

**Erwartet:**

```
test-job      passed
deploy-prod   manual     (wartet auf Klick)
```

  * `deploy-review` fehlt, denn wir sind auf `main`
  * `docs-job` fehlt, denn in `docs/` hat sich nichts geaendert
  * Die Pipeline bleibt im Status **manual** (blockiert), bis jemand bei `deploy-prod` auf **Play** klickt
  * Klicke auf **Play**: der Produktiv-Deploy laeuft, die Pipeline wird **passed**

![Dieselbe Datei, zwei Branches](bilder/08-main-gegen-feature-branch.svg)

## Schritt 3: Verhalten auf einem Feature-Branch

  * **Code** -> **Branches** -> **New branch**, Name `feature-1`, Quelle `main`
  * Auf dem Branch eine beliebige Datei aendern (z.B. in der `README.md` einen Satz ergaenzen (nicht im docs - verzeichnis) und committen

**Erwartet:**

```
test-job        passed
deploy-review   passed     ("Review-Deploy fuer Branch feature-1")
```

  * `deploy-prod` fehlt, denn wir sind nicht auf `main`
  * `docs-job` fehlt, denn `docs/` ist unveraendert

## Schritt 4: changes ausloesen

  * Auf dem Branch `feature-1` eine neue Datei `docs/info.md` anlegen (Inhalt egal) und committen

**Erwartet:**

```
test-job        passed
docs-job        passed
deploy-review   passed
```

## Stolperfalle: changes ohne compare_to

![changes und compare_to](bilder/09-changes-und-compare-to.svg)

Lass einmal `compare_to: refs/heads/main` weg und lege einen **neuen** Branch an.
Beim ersten Push auf einen neuen Branch hat GitLab keinen Vergleichsstand und wertet
`changes` als **wahr**. Der `docs-job` laeuft dann, obwohl nichts in `docs/` geaendert wurde
(so im Test beobachtet). Mit `compare_to: refs/heads/main` vergleicht GitLab gegen `main`
und das Ergebnis stimmt.

## Zusammenfassung

| Situation | Regel |
|-----------|-------|
| Nur auf `main` | `if: $CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH` |
| Nur auf Feature-Branches | `if: $CI_COMMIT_BRANCH != $CI_DEFAULT_BRANCH` |
| Erst nach Klick | `when: manual` |
| Nur bei Datei-Aenderung | `changes: paths: [...]` mit `compare_to` |
| Keine Regel passt | Job laeuft nicht |

## Aufraeumen

  * Branch `feature-1` loeschen (**Code** -> **Branches** -> Muelleimer)
  * Danach die Pipeline-Datei fuer die naechste Uebung wieder ersetzen
