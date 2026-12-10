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

## Skip verbieten: Push Rule (Premium, nicht getestet)

Einen Schalter, der `[skip ci]` und `[ci skip]` wirkungslos macht, haben wir nicht gefunden.
`workflow: rules` hilft nicht (getestet: der Commit mit `[skip ci]` wurde trotz der Regel `when: always` uebersprungen).
Man kann es nur verbieten, mit einer **Push Rule**:

  * Eine Push Rule prueft beim Push auf dem Server. Besteht ein Commit die Pruefung nicht, wird der ganze Push abgelehnt
  * Push Rules gibt es laut Doku ab Premium. Auf unserem Free-Account liefert die API `404 Not Found`, deshalb ist dieser Abschnitt **nicht getestet**
  * Einstellung (Klickweg aus der Doku): **Settings** -> **Repository** -> **Push rules**, Feld "Reject expression in commit messages":

```
(?i)\[(ci[ _-]skip|skip[ _-]ci)\]
```

  * `(?i)` ignoriert Gross- und Kleinschreibung, `ci[ _-]skip` und `skip[ _-]ci` decken beide Reihenfolgen und die Trenner Leerzeichen, Unterstrich und Bindestrich ab. Die Klammern sind maskiert (`\[` und `\]`)
  * Wirkung: `git commit -m "Doku angepasst [skip ci]"` und `git push` werden abgelehnt (Meldung sinngemaess "Commit message contains the forbidden pattern ..."). Die Nachricht aendern (`git commit --amend`) und neu pushen
  * `git commit -m "skip-ci erklaert"` geht durch, weil die Klammern fehlen
  * `git push -o ci.skip` erfasst die Push Rule nicht, sie prueft nur die Commit-Nachricht

## Welcher Weg wann?

| Wunsch | Weg |
|---|---|
| Einzelner Commit ohne Pipeline (nur Doku geaendert) | `[skip ci]` in der Commit-Nachricht |
| Einzelner Push ohne Pipeline, Nachricht sauber halten | `git push -o ci.skip` |
| Bestimmte Branches dauerhaft ohne Pipeline | `workflow: rules` mit `when: never` |
| Projekt stilllegen | CI/CD in den Projekt-Einstellungen ausschalten |
| `[skip ci]` im Team verbieten | Push Rule auf die Commit-Nachricht (Premium) |

## Hinweise

  * Ein uebersprungener Commit hat trotzdem einen Eintrag in der Pipeline-Liste (Status `Skipped`), aber keine Jobs
  * Einen Job statt der ganzen Pipeline auslassen: `rules:` am Job (siehe Seite "Rules: Wann laeuft ein Job?")
  * Getestet auf gitlab.com, GitLab 19.7.0-pre (Stand 10.12.2026)

## Aufraeumen

  * Falls du CI/CD abgeschaltet hast: wieder einschalten
  * Testprojekt loeschen: **Settings** -> **General** -> **Advanced** -> **Delete project**
