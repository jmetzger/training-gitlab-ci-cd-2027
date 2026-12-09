# Docker in der Pipeline

![Docker in der Pipeline](bilder/docker-in-der-pipeline.svg)

## Ziel

  * Jobs in einem Docker-Container laufen lassen (`image:`)
  * Ein Docker-Image **in der Pipeline bauen** und in die GitLab Registry legen (Kaniko)
  * Das gebaute Image als Hilfs-Container testen (`services:`)
  * Container in der Pipeline **starten und stoppen** (Docker-in-Docker)
  * Eine **Umgebung** (Environment) anlegen und per Klick wieder abbauen

## Hintergrund (Walkthrough)

Auf gitlab.com laeuft jeder Job in einem **frischen Docker-Container**. Welcher, bestimmt `image:`.

| Schluesselwort | Bedeutung |
|----------------|-----------|
| `image:` | In diesem Container laeuft das `script:` des Jobs |
| `services:` | Zusaetzliche Container neben dem Job (Datenbank, Webserver, ...), erreichbar ueber den Namen/`alias` |
| Kaniko | Baut Images **ohne Docker-Daemon**, einfach und sicher auf Shared Runnern |
| Docker-in-Docker (`docker:dind`) | Ein echter Docker-Daemon als Service: `docker run`, `docker stop` usw. im Job |
| `environment:` | Zeigt in GitLab, was wo deployt ist (Deployments > Environments) |

## Voraussetzung

  * Projekt `pipeline-training` aus Block 2 (leere `.gitlab-ci.yml` ist ok, sie wird ersetzt)

## Schritt 1: Dockerfile und Webseite anlegen

Im Projekt: **+** > **New file**.

Datei `index.html`:

```
<h1>Hallo aus der Pipeline</h1>
```

Datei `Dockerfile`:

```
FROM nginx:alpine
COPY index.html /usr/share/nginx/html/index.html
```

## Schritt 2: Pipeline einfuegen

Build > Pipeline editor, Inhalt komplett ersetzen durch den Inhalt von
[01-docker-in-der-pipeline/.gitlab-ci.yml](01-docker-in-der-pipeline/.gitlab-ci.yml)
(einfuegen, nicht tippen) und **Commit changes**.

## Schritt 3: Ergebnis ansehen

Build > Pipelines > die neue Pipeline oeffnen. Es laufen drei Stages: `build`, `test`, `run`.

| Job | Was du im Log siehst |
|-----|----------------------|
| `build-image` | Kaniko baut das Image und schiebt es in die Registry |
| `in-alpine` | `NAME="Alpine Linux"` |
| `in-python` | `Python 3.12.x` |
| `test-image` | `Starting service registry.gitlab.com/...`, danach `<h1>Hallo aus der Pipeline</h1>` |
| `start-stop-container` | `docker run`, `docker ps` (Status `Up`), die Webseite, `docker stop`, `docker rm` |
| `deploy-review` | Umgebung `review/main` wird angelegt |

Das gebaute Image liegt unter **Deploy > Container Registry**.

## Schritt 4: Umgebung per Klick abbauen

  1. **Operate > Environments**: Die Umgebung `review/main` ist `Available`.
  2. In der Pipeline beim Job `stop-review` auf **Play** klicken (er ist manuell).
  3. Danach steht die Umgebung auf `Stopped`.

Genau so raeumt man in der Praxis Review-Umgebungen pro Branch auf.

## Hinweise

  * Alle Werte wie `$CI_REGISTRY_IMAGE` und `$CI_REGISTRY_USER` stellt GitLab selbst bereit, du legst nichts an.
  * `docker:dind` braucht `DOCKER_TLS_CERTDIR: "/certs"`, sonst findet der Client den Daemon nicht.
  * `echo "Text: $X"` in `script:` geht nur in einfachen Anfuehrungszeichen (YAML-Falle, siehe Block 2).

## Aufraeumen

Deploy > Container Registry: Repository loeschen (optional).
