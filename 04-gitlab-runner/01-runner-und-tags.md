# GitLab Runner: Wer fuehrt meine Jobs aus?

![GitLab Runner im Ueberblick](bilder/runner-ueberblick.svg)

## Ziel

  * Verstehen, dass GitLab die Jobs nur verteilt und ein **Runner** sie ausfuehrt
  * Die drei Arten von Runnern und die Executors kennen
  * Mit **Tags** steuern, welcher Runner einen Job bekommt
  * Einen Job erkennen, der auf `pending` haengt (stuck)

## Voraussetzung

  * Projekt `pipeline-training` aus Block 2

## Hintergrund

| Begriff | Bedeutung |
|---------|-----------|
| Runner | Programm, das bei GitLab nach Jobs fragt und sie ausfuehrt |
| Shared Runner | Von GitLab betrieben, fuer alle Projekte (auf gitlab.com sofort nutzbar) |
| Group / Project Runner | Vom Team betrieben, fuer eine Gruppe oder ein einzelnes Projekt |
| Executor | Wie der Runner den Job ausfuehrt: `docker` (Standard), `kubernetes`, `shell` |
| Tag | Beschriftung am Runner und am Job. Ein Job laeuft nur auf einem Runner, der alle seine Tags hat |

Ein Job ohne `tags:` darf auf jedem Runner laufen, der untagged Jobs annimmt.

## Schritt 1: Pipeline mit drei Jobs

  * **Build** -> **Pipeline editor**, Inhalt ersetzen:

```
stages:
  - test

# 1) Ohne Tags: nimmt irgendeinen passenden Runner
ohne-tag:
  stage: test
  script:
    - echo "Ich laufe auf einem Shared Runner"
    - echo "Runner-Beschreibung = $CI_RUNNER_DESCRIPTION"
    - echo "Runner-Tags = $CI_RUNNER_TAGS"

# 2) Mit dem Tag der gitlab.com Shared Runner: laeuft
mit-passendem-tag:
  stage: test
  tags:
    - saas-linux-small-amd64
  script:
    - echo "Ich habe den Tag saas-linux-small-amd64"
    - echo "Runner-Tags = $CI_RUNNER_TAGS"

# 3) Mit einem Tag, den kein Runner hat: bleibt haengen (stuck)
mit-fehlendem-tag:
  stage: test
  tags:
    - gpu
  script:
    - echo "Das siehst du nie, bis ein Runner mit Tag gpu existiert"
```

  * Committen und die Pipeline oeffnen

## Schritt 2: Ergebnis lesen

| Job | Status | Warum |
|-----|--------|-------|
| `ohne-tag` | gruen | Ein Shared Runner nimmt Jobs ohne Tag an |
| `mit-passendem-tag` | gruen | Der Shared Runner hat den Tag `saas-linux-small-amd64` |
| `mit-fehlendem-tag` | **pending** | Kein Runner hat den Tag `gpu` |

Im Log von `mit-passendem-tag` steht (so getestet):

```
Ich habe den Tag saas-linux-small-amd64
Runner-Tags = ["saas-linux-small-amd64"]
```

Im Log von `ohne-tag` steht die Beschreibung des Runners, hier
`k8s.saas-linux-small-amd64.runners-manager.gitlab.com/default`.

Die Pipeline bleibt auf **running**, solange der dritte Job wartet. Der Job startet von selbst,
sobald ein Runner mit dem Tag `gpu` online ist. Ohne so einen Runner laeuft er in ein Timeout.

## Schritt 3: Stuck-Job untersuchen

Ein Job auf `pending` hat meist einen von zwei Gruenden:

  * Es gibt keinen Runner, der **alle** Tags des Jobs hat (Tippfehler, falscher Tag)
  * Der passende Runner ist offline oder ausgelastet

Pruefen:

  * Welche Tags verlangt der Job? Im Job selbst unter `tags:` nachsehen
  * Welche Runner gibt es? **Settings** -> **CI/CD** -> **Runners** (Klickweg nach Doku, nicht in der Uebung geklickt)
  * Hat der Runner den verlangten Tag und ist er online?

Zum Testen: Aendere `gpu` auf `saas-linux-small-amd64`, committe, und der Job laeuft durch.

## Eigener Runner (Demo des Trainers)

Auf gitlab.com brauchen die Teilnehmer keinen eigenen Runner. Fuer die Demo gilt der Ablauf in drei Schritten
(nicht getestet, nur zur Orientierung):

  1. Im Projekt unter **Settings** -> **CI/CD** -> **Runners** einen Project Runner anlegen. GitLab zeigt einen Token.
  2. Auf einer Maschine mit Docker `gitlab-runner register` ausfuehren (URL `https://gitlab.com`, Token, Executor `docker`).
  3. Der Runner erscheint in der Liste. Jobs mit seinen Tags laufen jetzt dort.

## Wie viele Jobs gleichzeitig? (concurrent)

Ein Runner fuehrt standardmaessig nur **einen** Job zugleich aus (`concurrent = 1`). Weitere Jobs stehen auf `pending`, bis der Runner frei ist
(nicht getestet, nach Doku). Die Einstellung steht in `/etc/gitlab-runner/config.toml` auf dem Runner-Host:

```
concurrent = 4

[[runners]]
  name = "mein-runner"
  limit = 4
  executor = "docker"
```

  * `concurrent` ist die globale Obergrenze fuer alle `[[runners]]`-Eintraege zusammen
  * `limit` begrenzt nur diesen einen Eintrag (`0` = unbegrenzt, aber nie mehr als `concurrent`)
  * Nach der Aenderung: `sudo gitlab-runner restart` (der Runner liest die Datei auch von selbst neu ein)
  * Docker-Executor: jeder Job bekommt einen eigenen Container, parallele Jobs sind unkritisch, solange CPU und RAM reichen
  * Shell-Executor: alle Jobs teilen sich das System, feste Pfade und Ports koennen kollidieren
  * Beim Kubernetes-Runner steht der Wert in den Helm-Values (`concurrent: 4`), jeder Job ist ein eigener Pod

**Den Wert sieht man nicht in der Weboberflaeche.** Unter **Settings** -> **CI/CD** -> **Runners** stehen Status, Version, Executor und Tags,
und in der Job-Liste des Runners siehst du, wie viele Jobs gerade laufen. Das Limit selbst steht nur in der `config.toml` (oder den Helm-Values).

Indirekt pruefen: Pipeline mit sechs Jobs in einer Stage (`sleep 60`). Die Zahl der Jobs auf `running` ist das wirksame Limit, der Rest steht auf `pending`.
Die Shared Runner von gitlab.com skalieren selbst, dort bremsen eher Compute-Minuten.

## Zusammenfassung

| Frage | Antwort |
|-------|---------|
| Wer fuehrt Jobs aus? | Ein Runner, nicht GitLab selbst |
| Welcher Runner nimmt den Job? | Einer, der alle `tags:` des Jobs hat |
| Job ohne `tags:` | Laeuft auf einem Runner, der untagged Jobs annimmt |
| Job auf `pending` | Kein passender Runner online, Tags pruefen, oder `concurrent` ausgeschoepft |
| Jobs gleichzeitig | `concurrent` in der `config.toml` (Standard 1), nicht in der Weboberflaeche sichtbar |

## Aufraeumen

  * Haengt die Pipeline noch auf `pending`: **Build** -> **Pipelines** -> Pipeline waehlen -> **Cancel pipeline**
