# Docker Image erstellen mit CI/CD - Pipeline

![FastAPI-Image mit Kaniko bauen](bilder/fastapi-image-bauen.svg)

## Ziel

  * Ein fertiges FastAPI-Projekt importieren
  * Ein Docker-Image mit Kaniko bauen (ohne `docker:dind`) und in die GitLab Registry legen
  * Das Image aus der Registry starten

## Schritt 1: Einloggen in gitlab

https://gitlab.com mit deinem Teilnehmer-Account (`training.tn<X>`).

## Schritt 2: Projekt importieren (neues Projekt/Repo anlegen)

https://gitlab.com/projects/new#import_project

**Repository by URL** waehlen und folgende URL eintragen:

```
https://gitlab.com/jmetzger/training-gitlab-cicd-php-with-hello-world.git
```

Als Projektnamen einen beliebigen verwenden (mit gemeinsamem Account eindeutig, z.B. `fastapi-<dein-name>`).

```
Visibility: public
```

Das Projekt enthaelt:

```
src/                 <- die FastAPI-Anwendung
requirements.txt     <- Python-Abhaengigkeiten
Dockerfile           <- Multi-Stage-Build
.gitlab-ci.yml       <- Pipeline mit Kaniko
```

## Schritt 3: Pipeline ausfuehren

Der Import loest die Pipeline nicht von selbst aus.

  1. **Build > Pipelines** > **Run pipeline**
  2. Branch **master** > **Run pipeline**
  3. Den Job `build-image` oeffnen und das Log ansehen

Am Ende des Logs steht:

```
Image successfully built and pushed!
Image tags:
  - registry.gitlab.com/<namespace>/<projekt>:<commit-sha>
  - registry.gitlab.com/<namespace>/<projekt>:latest
```

## Schritt 4: Image in der Registry ansehen

**Deploy > Container Registry**: Dort liegen die Tags `latest` und der Commit-Hash.
Der Eintrag `cache` ist der Kaniko-Cache, er macht den naechsten Build schneller.

## Schritt 5: Image starten (optional, wenn Docker verfuegbar ist)

Auf der Bastion-VM (public-Projekte brauchen kein Login):

```
docker run -d --rm -p 8000:8000 --name fastapi-<dein-name> registry.gitlab.com/<namespace>/<projekt>:latest
curl localhost:8000/health
```

Ausgabe:

```
{"status":"healthy"}
```

Aufraeumen:

```
docker stop fastapi-<dein-name>
```

Tipp: Auf der gemeinsamen VM sehen alle Teilnehmer dieselben Container. Port und Containername deshalb eindeutig waehlen (z.B. `-p 800<X>:8000`).

## Hinweise

  * Die Pipeline authentifiziert sich selbst an der Registry (`CI_REGISTRY_USER`, `CI_REGISTRY_PASSWORD`), du legst nichts an.
  * Die Pipeline laeuft nur auf `main`, `master`, `develop` und Tags (`only:`).
  * Getestet auf gitlab.com: Pipeline gruen, Image aus der Registry gestartet, `/` und `/health` antworten.

## Aufraeumen

**Settings > General > Advanced > Delete project** (oder nur in **Deploy > Container Registry** das Repository loeschen).
