# Runner erst spaeter anlegen: Was passiert mit dem wartenden Job?

## Frage

Ein Job ist gestartet, findet aber keinen Runner (stuck). Danach wird ein passender
Runner angelegt. Greift der Runner den alten Job noch auf?

## Antwort

Ja. Der Job steht auf `pending` und wartet in der Warteschlange. "stuck" ist nur der
Hinweis, dass gerade kein passender Runner da ist. Ein neu registrierter Runner holt
sich den Job. Retry oder eine neue Pipeline sind nicht noetig.

## Test auf gitlab.com (17.12.2026, Uhrzeiten in UTC)

| Zeit | Was passiert ist |
|------|------------------|
| 14:29:23 | Job mit Tag `gpu` erstellt, kein passender Runner |
| nach 3 Minuten | Job noch `pending`, kein Runner |
| 14:32:30 | neuer Project Runner mit Tag `gpu` registriert und gestartet |
| 14:32:36 | der **alte Job** startet auf dem neuen Runner |
| 14:32:41 | Job `success` |

## Selbst nachstellen

### Schritt 1: Job ohne passenden Runner starten

In einem eigenen Projekt die Datei `.gitlab-ci.yml` anlegen:

```
gpu-job:
  tags:
    - gpu
  script:
    - echo "laeuft auf dem spaeter angelegten Runner"
```

Nach dem Commit unter **Build** -> **Jobs** nachsehen: Der Job ist `pending` und als
stuck markiert.

### Schritt 2: Project Runner auf gitlab.com anlegen

  1. **Settings** -> **CI/CD** -> **Runners** -> **New project runner**
  1. Tags: `gpu`
  1. **Create runner** und den Token (beginnt mit `glrt-`) kopieren

### Schritt 3: Runner registrieren und starten

Auf einem Rechner mit Docker (ersetze `glrt-...` durch deinen Token):

```
docker run -d --name t-gpu-runner gitlab/gitlab-runner:latest
docker exec -e CI_SERVER_TOKEN="glrt-..." t-gpu-runner gitlab-runner register --non-interactive --url https://gitlab.com --executor shell
```

### Schritt 4: Job beobachten

Unter **Build** -> **Jobs** laeuft der alte Job nach wenigen Sekunden los.

## Wann der neue Runner den Job NICHT nimmt

| Ursache | Loesung |
|---------|---------|
| Runner hat nicht **alle** Tags des Jobs | Tags am Runner ergaenzen |
| Job hat keine Tags, "Run untagged jobs" ist aus | Haken setzen |
| Runner ist "Protected", Branch ist nicht protected | Haken entfernen oder protected Branch nutzen |
| Runner ist pausiert oder offline | Runner starten bzw. fortsetzen |
| Runner ist dem Projekt nicht zugewiesen | Runner zuweisen (**Assign to project**) |
| Job ist schon fehlgeschlagen (zu lange gewartet) | **Retry** |

## Wie lange wartet der Job?

| Situation | GitLab bricht den Job ab nach |
|-----------|-------------------------------|
| kein passender Runner online (stuck) | ca. 1 Stunde |
| Job wartet allgemein auf einen Runner | 24 Stunden |

Diese Zeiten sind nicht getestet.

## Sonderfall: vorhandenen Runner nachtraeglich zuweisen

In einem frueheren Test (11.12.2026) wurde ein bereits vorhandener Runner einem Projekt
zugewiesen. Der alte Job blieb laenger als 3 Minuten `pending`, eine neue Pipeline lief
dagegen sofort. Wenn so ein Job nicht anlaeuft: abbrechen und **Retry**.

## Aufraeumen

```
docker rm -f t-gpu-runner
```

Danach den Runner unter **Settings** -> **CI/CD** -> **Runners** loeschen.
