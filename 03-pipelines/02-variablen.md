# Variablen

## Ziel

  * Eigene Variablen in der `.gitlab-ci.yml` definieren und ueberschreiben
  * Vordefinierte `CI_*`-Variablen nutzen
  * Eine geheime Variable in den Projekt-Einstellungen anlegen und maskieren

## Voraussetzung

  * Projekt `pipeline-training` aus Block 2

## Hintergrund

Variablen kann man an drei Stellen setzen:

| Wo | Gilt fuer | Typischer Einsatz |
|----|-----------|-------------------|
| `variables:` auf oberster Ebene | alle Jobs | Standardwerte |
| `variables:` im Job | nur diesen Job | Ueberschreiben fuer einen Job |
| **Settings** -> **CI/CD** -> **Variables** | das ganze Projekt | Passwoerter, Tokens (nicht im Repository!) |

![Woher kommen Variablen?](bilder/04-variablen-quellen.svg)

## Schritt 1: Geheime Variable in den Einstellungen anlegen

  * **Settings** -> **CI/CD** -> **Variables** -> **Add variable**
  * Einstellungen:

```
Key:                 MY_SECRET
Value:               geheim12345
Visibility:          Masked
Flags:               Protect variable NICHT anhaken
```

  * **Add variable** klicken

Hinweis: Eine maskierte Variable braucht mindestens 8 Zeichen.
Warum "Protect variable" nicht? Geschuetzte Variablen stehen nur auf geschuetzten
Branches zur Verfuegung (`main`), nicht auf Feature-Branches.

## Schritt 2: Pipeline mit Variablen

  * **Build** -> **Pipeline editor**, Inhalt ersetzen:

```
stages:
  - test

variables:
  GREETING: "Hallo"
  TARGET: "Welt"

ohne-override:
  stage: test
  script:
    - echo "$GREETING $TARGET"

mit-override:
  stage: test
  variables:
    TARGET: "Training"
  script:
    - echo "$GREETING $TARGET"
    - echo "Branch = $CI_COMMIT_BRANCH"
    - echo "Projekt = $CI_PROJECT_NAME"
    - echo "Pipeline-ID = $CI_PIPELINE_ID"
    - echo "MY_SECRET gesetzt = ${MY_SECRET:+ja}"
    - echo "MY_SECRET Wert = $MY_SECRET"

# Variablen aus Settings -> CICD -> können nicht überschrieben werden 
cicd-variable:
  stage: test
  variables: 
    MY_SECRET: "neu neu neu"
  script:
    - echo "MY_SECRET Wert = $MY_SECRET"
```

  * Committen und beide Job-Logs oeffnen

**Erwartet:**

Log von `ohne-override`:

```
$ echo "$GREETING $TARGET"
Hallo Welt
```

Log von `mit-override`:

```
Hallo Training
Branch = main
Projekt = pipeline-training
Pipeline-ID = 3174422478
MY_SECRET gesetzt = ja
MY_SECRET Wert = [MASKED]
```

Log von `cicd-variable`:

```
$ echo "MY_SECRET Wert = $MY_SECRET"
MY_SECRET Wert = geheim12345
```

![Job-Variable schlaegt globale Variable](bilder/05-variable-ueberschreiben.svg)

Was lernen wir daraus?

  * Die Job-Variable `TARGET` ueberschreibt die globale (`Hallo Training` statt `Hallo Welt`)
  * Vordefinierte Variablen wie `CI_COMMIT_BRANCH` sind automatisch da
  * Die geheime Variable ist im Job verfuegbar (`gesetzt = ja`), ihr Wert erscheint im Log aber
    nur als `[MASKED]`

## Schritt 3: Ohne Maskierung waere es sichtbar

  * Aendere `MY_SECRET` in den Einstellungen auf **Visible** (Variable bearbeiten) und starte eine neue Pipeline
  * Der Wert steht jetzt im Klartext im Log
  * Stelle `MY_SECRET` danach wieder auf **Masked**

![Masked oder Visible](bilder/06-masked-oder-visible.svg)

Merke: Maskierung ist ein Schutz gegen versehentliches Ausgeben, **kein** Schutz gegen jemanden,
der die Pipeline-Datei veraendern darf (er kann den Wert z.B. ueber Umwege ausgeben).

## Zusammenfassung

| Thema | Regel |
|-------|-------|
| Geltungsbereich | Job-Variable schlaegt globale Variable |
| Geheimnisse | Nie in `.gitlab-ci.yml`, immer unter **Settings** -> **CI/CD** -> **Variables** |
| Maskiert | Wert wird im Log durch `[MASKED]` ersetzt |
| Vordefinierte Variablen | `CI_*`, stehen in jedem Job automatisch bereit |

## Aufraeumen

  * Variable `MY_SECRET` in den Einstellungen loeschen (Muelleimer-Symbol)
