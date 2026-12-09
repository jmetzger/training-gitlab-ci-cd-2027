# Uebung: Neue Version per SSH und Docker Compose ausrollen

![Neue Version per SSH und Compose ausrollen](bilder/deploy-per-ssh.svg)

## Ziel

Du aenderst `index.html`, pushst, die Pipeline baut ein neues Image und rollt es auf einer VM aus.

| Schritt | Wer | Womit |
|---------|-----|-------|
| Image bauen und in die Registry schieben | Job `build-image` | Kaniko |
| Neue Version auf der VM starten | Job `deploy` | SSH und `docker compose` |

Compose wird nur zum Ausrollen benutzt, nicht zum Bauen.

## Voraussetzung

- Projekt `pipeline-training` aus der Uebung "Docker in der Pipeline" (mit `index.html` und `Dockerfile`)
- Vom Trainer: Adresse der VM, dein Benutzer `tlnN` (N = deine Nummer) und das Passwort
- Deine Portnummer: 8000 plus N (tln3 nimmt 8003)

## Schritt 1: Schluesselpaar auf der VM anlegen

Melde dich mit PuTTY an der VM an (Benutzer `tlnN`) und fuehre aus:

```
mkdir -p ~/.ssh
ssh-keygen -t ed25519 -N "" -f ~/.ssh/deploy
cat ~/.ssh/deploy.pub >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
cat ~/.ssh/deploy
```

Der letzte Befehl zeigt den privaten Schluessel. Markiere alles von `-----BEGIN` bis `-----END ... KEY-----` und kopiere es.
Der private Schluessel gehoert normalerweise nie auf einen Server. Hier ist es eine Vereinfachung fuer die Uebung.

## Schritt 2: Variablen anlegen

Im Projekt: **Settings > CI/CD > Variables > Add variable**. Lege diese vier an:

| Key | Value | Type |
|-----|-------|------|
| `SSH_PRIVATE_KEY` | der kopierte Schluessel, mit einer Leerzeile am Ende | File |
| `VM_HOST` | Adresse der VM | Variable |
| `VM_USER` | dein Benutzer, z.B. `tln3` | Variable |
| `APP_PORT` | deine Portnummer, z.B. `8003` | Variable |

`Type` muss bei `SSH_PRIVATE_KEY` auf **File** stehen. Ohne die Zeilenschaltung nach `-----END ... KEY-----` lehnt SSH den Schluessel ab.

## Schritt 3: Dateien anlegen

Lege im Projekt eine `docker-compose.yml` an (Web IDE: Datei anlegen, Inhalt einfuegen):

```
services:
  web:
    image: ${IMAGE}
    ports:
      - "${APP_PORT}:80"
    restart: unless-stopped
```

Ersetze dann den Inhalt der `.gitlab-ci.yml` komplett durch die Datei
[02-deploy-per-ssh/.gitlab-ci.yml](02-deploy-per-ssh/.gitlab-ci.yml) und committe auf `main`.

## Schritt 4: Ergebnis pruefen

Die Pipeline hat zwei Jobs, `build-image` und `deploy`. Beide werden gruen.
Das Log von `deploy` endet mit dem Inhalt der Seite.
Oeffne im Browser `http://<VM-Adresse>:<deine Portnummer>`. Du siehst deine `index.html`.

## Schritt 5: Neue Version ausrollen

Aendere `index.html`, z.B. `<h1>Hallo von der VM, Version 2</h1>`, und committe auf `main`.
Nach der Pipeline zeigt dieselbe Adresse die neue Version.

Auf der VM siehst du, dass das Image-Tag dem Commit entspricht:

```
docker ps
```

## Was lernen wir daraus?

- Das Image traegt den Commit als Tag (`$CI_COMMIT_SHORT_SHA`). Jede Version ist eindeutig und laesst sich wieder ausrollen.
- `docker compose up -d --pull always` ersetzt nur den Container, dessen Image sich geaendert hat.
- Mehrere Teilnehmer teilen sich einen Docker-Daemon. Der Projektname `-p web-<benutzer>` und der eigene Port verhindern, dass ihr euch gegenseitig ersetzt.
- Die Anmeldung an der Registry macht der Job selbst mit dem Job-Token (`CI_REGISTRY_PASSWORD`). Auf der VM ist kein Passwort abgelegt.

## Hinweise

- `Permission denied (publickey)` im Log: Der Schluessel wurde falsch kopiert (Zeilenschaltung am Ende fehlt oder `Type` ist nicht `File`).
- Die Seite ist nicht erreichbar, obwohl der Job gruen ist: Pruefe, ob deine Portnummer eindeutig ist.
- Der Job `deploy` laeuft nur auf `main`, auf Feature-Branches gibt es nur `build-image`.

## Aufraeumen

Auf der VM:

```
cd ~/app
docker compose -p web-$USER down
```
