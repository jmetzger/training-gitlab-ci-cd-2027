# Pipeline abschalten

## Ziel

  * Vier Wege kennen, eine Pipeline nicht laufen zu lassen
  * Wissen, wann man welchen nimmt
  * Die Falle bei `workflow: rules` im Merge Request kennen

![Pipeline abschalten: vier Wege](bilder/13-pipeline-abschalten.svg)

## Voraussetzung

  * Ein leeres Testprojekt auf gitlab.com, z.B. `t-abschalten`
  * Git auf der Bastion fuer den optionalen Schritt 3

## Schritt 1: Ausgangspipeline

  * **Build** -> **Pipeline editor**, Inhalt ersetzen und committen:

```
hallo:
  script:
    - echo "Pipeline laeuft auf $CI_COMMIT_REF_NAME"
```

  * Unter **Build** -> **Pipelines** laeuft eine Pipeline durch (Status `Passed`)

## Schritt 2: Einen Commit ueberspringen mit `[skip ci]`

  1. Eine beliebige Datei aendern, z.B. eine `README.md` anlegen
  1. Commit-Nachricht: `Nur Doku [skip ci]`
  1. Unter **Build** -> **Pipelines**: die Pipeline fuer diesen Commit hat den Status `Skipped`, es laufen keine Jobs

  * Die Pipeline taucht in der Liste auf, hat aber keine Jobs. Der Commit wird sichtbar als uebersprungen markiert

Welche Schreibweisen greifen (getestet, jeweils ein Commit auf `main`):

| Commit-Nachricht | Pipeline |
|---|---|
| `Test [skip ci]` | `Skipped` |
| `Test [ci skip]` | `Skipped` |
| `Test [SKIP CI]` | `Skipped` |
| `Test [skip-ci]` | `Skipped` |
| `Test skip-ci` (ohne Klammern) | laeuft normal |

  * Es zaehlen die eckigen Klammern. Ohne Klammern passiert nichts
  * Auch der Titel eines Merge Requests kann `[skip ci]` enthalten (nur ab GitLab 19.5, nicht getestet)
  * Gross- und Kleinschreibung ist egal, zwischen den Woertern geht auch ein Bindestrich

## Schritt 3: Einen Push ueberspringen (optional)

Mit einem lokalen Klon des Projekts:

```
echo a > datei.txt
git add datei.txt
git commit -m "Aenderung ohne Pipeline"
git push -o ci.skip origin main
```

  * Ergebnis wie bei `[skip ci]`: Pipeline mit Status `Skipped`
  * Der Vorteil: die Commit-Nachricht bleibt sauber
  * Ein Push ohne `-o ci.skip` startet die Pipeline ganz normal

## Schritt 4: Pro Branch abschalten mit `workflow: rules`

  1. Pipeline editor, oben in der Datei ergaenzen:

```
workflow:
  rules:
    - if: $CI_COMMIT_REF_NAME =~ /^feature\//
      when: never
    - when: always

hallo:
  script:
    - echo "Pipeline laeuft auf $CI_COMMIT_REF_NAME"
```

  1. Auf `main` committen: die Pipeline laeuft (Regel 2 `when: always`)
  1. Branch `feature/neu` anlegen (**Code** -> **Branches** -> **New branch**), dort einen Commit machen
  1. Ergebnis: auf `feature/neu` entsteht **keine** Pipeline (Regel 1 `when: never`)
  1. Merge Request von `feature/neu` nach `main` anlegen: auch dort entsteht keine Pipeline

  * `workflow: rules` entscheidet, ob die ganze Pipeline erzeugt wird. Die Regeln gelten also vor allen Jobs

### Die Falle: `$CI_COMMIT_BRANCH` im Merge Request

Wer die Regel mit `$CI_COMMIT_BRANCH` schreibt, blockiert nur normale Branch-Pipelines:

```
workflow:
  rules:
    - if: $CI_COMMIT_BRANCH =~ /^feature\//
      when: never
    - when: always
```

  * Im Merge Request ist `$CI_COMMIT_BRANCH` **leer**. Die Regel trifft nicht zu, `when: always` greift, und der MR startet trotzdem eine Pipeline (Quelle `merge_request_event`)
  * Mit `$CI_COMMIT_REF_NAME` stimmt der Vergleich in beiden Faellen, auf dem Branch und im MR

## Schritt 5: Ganz abschalten: CI/CD fuer das Projekt

  1. **Settings** -> **General** -> **Visibility, project features, permissions**
  1. Den Schalter **CI/CD** ausschalten, speichern
  1. Pipeline manuell starten oder einen Commit machen: es entsteht nichts

Was sich dadurch aendert (per API getestet):

  * Pipeline manuell starten: `Pipelines are disabled!` (HTTP 403)
  * Ein neuer Commit startet keine Pipeline
  * Pipelines, Jobs, Pipeline-Schedules, Variables, Environments und Trigger liefern 403
  * Bereits vorhandene Pipelines sind nach dem Wiedereinschalten wieder da, sie werden nur ausgeblendet
  * Die Container Registry bleibt erreichbar, ihr Schalter hat sich nicht geaendert
  * Das Menue **Build** und **Settings** -> **CI/CD** fehlt laut Doku. Im Browser haben wir es nicht angesehen

Zum Wiedereinschalten denselben Schalter wieder anmachen.

## Wer darf ueberspringen, und wie verbietet man es? (nicht getestet)

Dieser Abschnitt stammt aus der GitLab-Doku und dem Quellcode (`lib/gitlab/ci/pipeline/chain/skip.rb`), wir haben ihn **nicht getestet**. Ein Free-Account hat die Funktionen nicht.

### Wer darf?

  * Jeder, der pushen darf, kann `[skip ci]` in die Commit-Nachricht schreiben oder `-o ci.skip` angeben. Eine eigene Berechtigung dafuer gibt es nicht
  * Auch der **Titel eines Merge Requests** zaehlt: steht dort `[skip ci]`, werden die Merge-Request-Pipelines uebersprungen (neu in GitLab 19.5, ab 19.7 allgemein verfuegbar). Ein MR im Merge Train wird dann aus dem Zug entfernt
  * Das Muster im Quellcode lautet `/\[(ci[ _-]skip|skip[ _-]ci)\]/i`, genau wie unsere Tests gezeigt haben

### Verbieten

| Weg | Tarif | Wirkung |
|---|---|---|
| Pipeline Execution Policy mit `skip_ci` (ab 17.7) | Ultimate | Steuert, wer `[skip ci]` benutzen darf. Ohne das Schluesselwort `skip_ci` wird die Direktive ignoriert, also darf es keiner |
| Scan Execution Policy mit `skip_ci` (ab 17.9) | Ultimate | Dasselbe fuer Pipelines mit erzwungenen Scans |
| Server Hook | self-managed, alle Tarife | Bekommt die Push-Optionen als Umgebungsvariablen (`GIT_PUSH_OPTION_<i>`) und kann so z.B. `ci.skip` ablehnen (Schluss aus der Doku) |

Beispiel aus der Doku: `[skip ci]` ist verboten, nur der Benutzer mit der ID 75 darf es:

```
skip_ci:
  allowed: false
  allowlist:
    users:
      - id: 75
```

  * `workflow: rules` hilft nicht (getestet: der Commit mit `[skip ci]` wurde trotz der Regel `when: always` uebersprungen)

### Weitere Direktiven

  * `git push -o ci.skip` ueberspringt nur Branch-Pipelines, **keine** Merge-Request-Pipelines (Doku). Die Push-Option steht nicht in der Commit-Nachricht
  * `git push -o ci.no_pipeline` erzeugt **gar keine** Pipeline, nicht einmal die leere mit Status `Skipped`. Die Policy-Einstellung dazu heisst `no_pipeline`
  * `git push -o integrations.skip_ci` ueberspringt CI/CD-Integrationen wie Jenkins. `ci.skip` tut das nicht

### Ab welcher GitLab-Version?

| Funktion | Seit |
|---|---|
| Pipeline Execution Policy mit `skip_ci` | 17.7 |
| Scan Execution Policy mit `skip_ci` | 17.9 |
| `[skip ci]` im Titel eines Merge Requests | eingefuehrt in 19.5, allgemein verfuegbar ab 19.7 |

  * Gelesen wurde die Doku zu **GitLab 19.7**. gitlab.com meldete beim Test `19.7.0-pre`
  * 19.7 ist laut Doku noch "Upcoming release", ein offizielles Datum haben wir nicht gefunden. GitLab veroeffentlicht monatlich am dritten Donnerstag. Daraus folgt voraussichtlich **Donnerstag, 17.12.2026**
  * Bei self-managed-Kunden mit aelterer Version kann der Merge-Request-Titel fehlen

### Quellen

  * Pipeline ueberspringen (`[skip ci]`, `[ci skip]`, MR-Titel, Hinweis auf die Policies): https://docs.gitlab.com/ci/pipelines/
  * Push-Optionen (`ci.skip`, `ci.no_pipeline`, `integrations.skip_ci`): https://docs.gitlab.com/topics/git/commit/
  * Merge-Request-Pipelines: https://docs.gitlab.com/ci/pipelines/merge_request_pipelines/
  * Pipeline Execution Policies, Abschnitt `skip_ci` und `no_pipeline` (Ultimate): https://docs.gitlab.com/user/application_security/policies/pipeline_execution_policies/
  * Scan Execution Policies, Abschnitt `skip_ci`: https://docs.gitlab.com/user/application_security/policies/scan_execution_policies/
  * Server Hooks (self-managed): https://docs.gitlab.com/administration/server_hooks/
  * CI/CD im Projekt ausschalten: https://docs.gitlab.com/user/project/settings/
  * Release-Rhythmus (dritter Donnerstag): https://docs.gitlab.com/policy/maintenance/
  * GitLab 19.7 (noch "Upcoming release"): https://docs.gitlab.com/releases/19/gitlab-19-7-released/
  * Quellcode, Muster und Bedingungen fuer das Ueberspringen: https://gitlab.com/gitlab-org/gitlab/-/blob/master/lib/gitlab/ci/pipeline/chain/skip.rb

## Welcher Weg wann?

| Wunsch | Weg |
|---|---|
| Einzelner Commit ohne Pipeline (nur Doku geaendert) | `[skip ci]` in der Commit-Nachricht |
| Einzelner Push ohne Pipeline, Nachricht sauber halten | `git push -o ci.skip` |
| Bestimmte Branches dauerhaft ohne Pipeline | `workflow: rules` mit `when: never` |
| Projekt stilllegen | CI/CD in den Projekt-Einstellungen ausschalten |
| `[skip ci]` im Team verbieten | Pipeline Execution Policy `skip_ci` (Ultimate) |

## Hinweise

  * Ein uebersprungener Commit hat trotzdem einen Eintrag in der Pipeline-Liste (Status `Skipped`), aber keine Jobs
  * Einen Job statt der ganzen Pipeline auslassen: `rules:` am Job (siehe Seite "Rules: Wann laeuft ein Job?")
  * Getestet auf gitlab.com, GitLab 19.7.0-pre (Stand 10.12.2026)

## Aufraeumen

  * Falls du CI/CD abgeschaltet hast: wieder einschalten
  * Testprojekt loeschen: **Settings** -> **General** -> **Advanced** -> **Delete project**
