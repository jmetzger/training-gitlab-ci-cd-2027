# Claude Code per Trigger in der Pipeline aufrufen

![Claude Code per Trigger in der Pipeline](bilder/claude-code-per-trigger.svg)

## Kurz gesagt

  * Der Trigger-Aufruf (siehe [Pipeline aus Jira ausloesen](16-pipeline-aus-jira-ausloesen.md)) startet eine Pipeline, ein Job darin ruft **Claude Code** ohne Dialog auf: `claude -p "Aufgabe"`
  * Die Aufgabe kommt als **input** vom Ausloeser (Jira-Regel oder curl) in den Job
  * Zugang zur KI: ein **API-Key** als maskierte CI/CD-Variable `ANTHROPIC_API_KEY`
  * Der Trigger-Teil (Token, Project ID, Aufruf) ist derselbe wie auf der Jira-Seite, hier steht nur, was neu dazukommt

## Voraussetzungen

  * Ein Projekt mit Trigger-Token und Project ID (Schritt 1 auf der Jira-Seite)
  * Ein API-Key aus der Claude Console (Abrechnung nach Verbrauch, nicht das Chat-Abo)
  * Ein Runner mit Internetzugang (Shared Runner reicht)

## Schritt 1: API-Key als Variable speichern

  * **Settings > CI/CD > Variables > Add variable**
  * Key: `ANTHROPIC_API_KEY`, Wert: der Key
  * **Mask variable** an, **Protect variable** an, wenn die Pipeline nur auf geschuetzten Branches laufen soll (`main`)
  * Der Key steht nie in der `.gitlab-ci.yml`

## Schritt 2: .gitlab-ci.yml

```
spec:
  inputs:
    aufgabe:
      default: "Fasse den Aufbau dieses Repositories in 5 Stichpunkten zusammen."
---
claude:
  image: node:24-alpine3.21
  timeout: 10m
  variables:
    AUFGABE: "$[[ inputs.aufgabe ]]"
  before_script:
    - apk add --no-cache git curl bash
    - curl -fsSL https://claude.ai/install.sh | bash
  script:
    - export PATH="$HOME/.local/bin:$PATH"
    - claude -p "$AUFGABE" --allowedTools "Read" --max-turns 5 --output-format json > ergebnis.json
    - cat ergebnis.json
  artifacts:
    paths:
      - ergebnis.json
  rules:
    - if: $CI_PIPELINE_SOURCE == "trigger"
```

  * `-p` (print) fuehrt Claude Code **nicht interaktiv** aus: Aufgabe rein, Antwort raus, Programm endet
  * `--allowedTools "Read"`: Claude darf nur Dateien lesen, nichts aendern, keine Shell-Befehle
  * `--max-turns 5` und `timeout: 10m` begrenzen Dauer und Kosten
  * `--output-format json` liefert u.a. die Felder `result` und `is_error`
  * `rules`: der Job laeuft nur bei Start per Trigger, wie auf der Jira-Seite
  * Das Beispiel ist bewusst nur lesend. Aenderungen am Code (`Edit`, `Write`, `Bash`) erst freigeben, wenn die Grenzen klar sind (siehe Sicherheit)

## Schritt 3: Mit curl ausloesen

```
export TRIGGER_TOKEN=<TRIGGER_TOKEN>
export PROJECT_ID=<PROJECT_ID>

curl --request POST \
  --header "Content-Type: application/json" \
  --data '{"inputs":{"aufgabe":"Welche Jobs und Stages hat die .gitlab-ci.yml?"}}' \
  "https://gitlab.com/api/v4/projects/$PROJECT_ID/trigger/pipeline?token=$TRIGGER_TOKEN&ref=main"
```

  * Antwort: JSON mit `web_url` der Pipeline, im Job-Log steht die Antwort von Claude
  * Im Artefakt `ergebnis.json` steht dieselbe Antwort im Feld `result`

## Schritt 4: Aus Jira ausloesen

  * Regel wie auf der Jira-Seite (Schritt 3), nur mit dem Input `aufgabe` statt `jira_key`:

```
{
  "token": "<TRIGGER_TOKEN>",
  "ref": "main",
  "inputs": {
    "aufgabe": "Pruefe Ticket {{issue.key}}: {{issue.summary.jsonEncode}}"
  }
}
```

  * Ticket-Texte sind fremde Eingaben und landen im Prompt (siehe Sicherheit)

## Sicherheit

  * **Prompt Injection**: Was im Ticket steht, liest Claude als Anweisung. Deshalb nur lesende Rechte (`--allowedTools "Read"`), kein `Bash`, keine weiteren Secrets im Job
  * Der Key gehoert in eine **maskierte** Variable, am besten **geschuetzt**, und darf nie im Log ausgegeben werden
  * Wer den Trigger-Token kennt, kann Claude auf deine Kosten starten: Token nur dort hinterlegen, wo er gebraucht wird, nicht mehr benoetigte widerrufen
  * Ohne `--bare` liest `claude -p` Hooks (`.claude/settings.json`) und MCP-Server (`.mcp.json`) aus dem Repository, auch aus fremdem Code. `--bare` ueberspringt das (laut Doku fuer Skripte empfohlen, braucht dann `ANTHROPIC_API_KEY`)
  * Kosten begrenzen: `--max-turns`, `timeout`, Parallelitaet begrenzen. Ergebnisse wie die jedes anderen Beitragenden pruefen
  * In Firmenumgebungen statt eigenem Key: Amazon Bedrock oder Google Vertex mit OIDC (keine langlebigen Keys), siehe Doku

## Erweiterungen

  * Aenderungen vorschlagen lassen: `--permission-mode acceptEdits` mit `--allowedTools "Read Edit Write"`, dann im Job einen Branch und einen Merge Request anlegen (braucht Project Access Token)
  * Ergebnis zurueck nach Jira schreiben: Jira REST API per `curl` (siehe Jira-Seite)
  * Die GitLab-Doku zeigt ausserdem ein Beispiel mit `@claude` in Kommentaren und einem GitLab-MCP-Server (als Beta gekennzeichnet)

## Hinweis

Nicht getestet (kein API-Key vorhanden): Pipeline und Installationsweg stammen aus der Anthropic-Doku (Stand 2026-12-18). Vor einer Vorfuehrung in einem Testprojekt durchspielen. Die Schreibweise von `--allowedTools` (Leerzeichen oder Komma) ist in der Doku uneinheitlich.

## Links

  * https://code.claude.com/docs/en/gitlab-ci-cd
  * https://code.claude.com/docs/en/headless
  * https://docs.gitlab.com/ci/triggers/
  * https://docs.gitlab.com/ci/inputs/
