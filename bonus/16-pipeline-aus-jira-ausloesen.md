# Pipeline aus Jira ausloesen

![Pipeline aus Jira ausloesen](bilder/pipeline-aus-jira.svg)

## Kurz gesagt

  * Eine Regel in **Jira Automation** schickt einen HTTP-Aufruf (**Send web request**)
  * GitLab nimmt ihn ueber ein **Pipeline trigger token** entgegen und startet die Pipeline
  * Die Jira-Integration von GitLab braucht man dafuer nicht

## Welche Ausloeser gibt es in Jira?

![Aufbau einer Jira-Regel](bilder/jira-ausloeser.svg)

Eine Jira-Regel besteht aus **Ausloeser (Trigger)**, optionalen **Bedingungen** und **Aktionen**. "Send web request" ist die Aktion, die GitLab aufruft. Wann die Regel laeuft, legt der Ausloeser fest:

| Ausloeser | Wann die Regel laeuft | Typischer Einsatz |
|---|---|---|
| **Manually triggered** | Jemand waehlt im Ticket den Eintrag der Regel (Menue mit den drei Punkten bzw. "Automation") | Pipeline per Knopfdruck starten |
| **Work item transitioned** | Der Status wechselt, z.B. nach "Deploy" | Pipeline startet beim Statuswechsel |
| **Work item created**, **Field value changed** | Ticket wird angelegt oder ein Feld aendert sich, z.B. Label `deploy` | Start ueber Label oder Feld |
| **Scheduled** | Zeitplan | Zeitsteuerung auf der Jira-Seite (in GitLab: Schedules) |
| **Incoming webhook** | Ein externes System ruft die Regel per URL auf | Umgekehrte Richtung: GitLab oder ein Skript startet eine Jira-Regel |

  * Regeln anlegen darf, wer im Jira-Projekt Administrator ist
  * Bei **Manually triggered** legt man in der Regel fest, wer den Eintrag sehen und benutzen darf
  * Mit einer **Bedingung** kann man einschraenken, z.B. nur Vorgangstyp "Story"
  * Zum Einstieg und fuer eine Vorfuehrung: **Manually triggered**, die Pipeline startet nur auf Klick
  * Ob die Regel gelaufen ist, zeigt das **Audit log** der Regel (Bedingungen, Antwort von GitLab)
  * Die Namen der Ausloeser stammen aus dem Kenntnisstand, nicht aus der Atlassian-Doku, und koennen je nach Jira-Version abweichen

## Schritt 1: Trigger-Token in GitLab anlegen

![Trigger-Token in GitLab anlegen](bilder/trigger-token-anlegen.svg)

Ein **Pipeline trigger token** (so heisst er in GitLab) ist ein Schluessel, der nur eines kann: eine Pipeline in genau diesem Projekt starten. Damit kann ein fremdes System wie Jira eine Pipeline starten, ohne dass dort ein persoenlicher Zugang hinterlegt wird. Er ist etwas anderes als ein Personal oder Project Access Token (der funktioniert hier nicht) und als das Job-Token `CI_JOB_TOKEN` (gilt nur im laufenden Job).

  * Im Projekt: **Settings > CI/CD**, Bereich **Pipeline trigger tokens**, dort **Add new token** (Rolle: Maintainer oder Owner)
  * Beschreibung eintragen (z.B. "Jira"), speichern
  * Den Token sofort kopieren: nur wer ihn angelegt hat, sieht ihn vollstaendig, andere sehen nur die ersten 4 Zeichen
  * Die **Project ID** notieren (Projektseite, Menue mit den drei Punkten, **Copy project ID**)
  * Der Token handelt mit den Rechten des Benutzers, der ihn angelegt hat. Nicht mehr benoetigte Token loeschen (**Revoke**)

## Schritt 2: .gitlab-ci.yml

```
spec:
  inputs:
    jira_key:
      default: "kein-ticket"
    jira_summary:
      default: ""
---
jira-job:
  variables:
    JIRA_KEY: "$[[ inputs.jira_key ]]"
    JIRA_SUMMARY: "$[[ inputs.jira_summary ]]"
  script:
    - 'echo "Ticket: $JIRA_KEY"'
    - 'echo "Titel: $JIRA_SUMMARY"'
  rules:
    - if: $CI_PIPELINE_SOURCE == "trigger"
```

  * Die Werte kommen als **inputs** an, jeder braucht einen `default`
  * Der Job laeuft durch die `rules` nur, wenn die Pipeline per Token gestartet wurde

## Schritt 3: Regel in Jira anlegen

![Wie kommt die Ticket-Nummer in den Job?](bilder/jira-datenfluss.svg)

  * **Projekteinstellungen > Automation**, neue Regel (in neueren Oberflaechen: Flow)
  * Ausloeser: siehe Tabelle oben, z.B. **Manually triggered** oder **Work item transitioned**
  * Aktion **Send web request**:

| Feld | Wert |
|---|---|
| URL | `https://gitlab.com/api/v4/projects/<PROJECT_ID>/trigger/pipeline` |
| Methode | POST |
| Header | `Content-Type: application/json` |
| Body | Custom data (eigenes Format) |

```
{
  "token": "<TRIGGER_TOKEN>",
  "ref": "main",
  "inputs": {
    "jira_key": "{{issue.key}}",
    "jira_summary": "{{issue.summary.jsonEncode}}"
  }
}
```

## Schritt 4: Mit curl testen

Zuerst ohne Jira, dann sieht man sofort, auf welcher Seite ein Fehler liegt. Den Token legt man in eine Variable, damit er nicht im Befehl steht:

```
export TRIGGER_TOKEN=<TRIGGER_TOKEN>
export PROJECT_ID=<PROJECT_ID>

curl --request POST \
  --header "Content-Type: application/json" \
  --data '{"inputs":{"jira_key":"TEST-1","jira_summary":"Probelauf"}}' \
  "https://gitlab.com/api/v4/projects/$PROJECT_ID/trigger/pipeline?token=$TRIGGER_TOKEN&ref=main"
```

  * `token` und `ref` (Branch oder Tag) stehen in der URL, die Inputs im JSON-Body
  * Antwort bei Erfolg: JSON mit `id`, `status` (z.B. `created`) und `web_url` der neuen Pipeline
  * Die `web_url` im Browser oeffnen: im Job-Log steht `Ticket: TEST-1`
  * Die Jira-Regel schickt denselben Aufruf, nur steht dort der Token im Body (Schritt 3)
  * Danach in Jira die Regel ausloesen
  * Ergebnis in Jira: **Audit log** der Regel
  * Ergebnis in GitLab: **Build > Pipelines**, die Pipeline ist als per Trigger gestartet markiert

## Typische Fehler

![Fehlersuche](bilder/jira-fehlersuche.svg)

| Meldung | Ursache |
|---|---|
| 404 Not Found | Project ID oder Token falsch |
| 400, keine Jobs in der Pipeline | `rules` passen nicht, oder die `.gitlab-ci.yml` fehlt auf dem Branch |
| 400, unbekannter Input | Name im Body passt nicht zu `spec:inputs` |
| Insufficient permissions to set pipeline variables | Es wurden `variables` statt `inputs` geschickt |

## Sicherheit

  * Wer die Jira-Regel bearbeiten darf, sieht den Token und kann Pipelines starten
  * Der Token handelt mit den Rechten des Benutzers, der ihn angelegt hat
  * Die Doku nennt kein Ablaufdatum: nicht mehr benoetigte Token loeschen (**Revoke**)
  * Titel und Beschreibung aus Jira sind fremde Eingaben: in Shell-Befehlen immer in Anfuehrungszeichen, nie mit `eval` ausfuehren

## Und zurueck nach Jira?

  * **GitLab for Jira Cloud** (App): zeigt Pipelines und Deployments im Ticket an, wenn der Ticket-Key z.B. in Branch oder Commit steht. Sie startet keine Pipelines.
  * Eigener Kommentar: der Job ruft die Jira REST API mit `curl` auf (API-Token als maskierte CI/CD-Variable)

## Hinweis

Nicht mit echtem Jira und gitlab.com getestet, die Angaben stammen aus der Doku und aus Kenntnisstand.

## Links

  * https://docs.gitlab.com/ci/triggers/
  * https://docs.gitlab.com/api/pipeline_triggers/
  * https://docs.gitlab.com/ci/inputs/
  * https://support.atlassian.com/cloud-automation/docs/jira-automation-actions/
