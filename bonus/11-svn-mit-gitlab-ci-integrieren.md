# SVN mit GitLab CI/CD integrieren

## Hintergrund

GitLab hat keine native SVN-Unterstuetzung. GitLab CI/CD ist auf Git ausgelegt. Es gibt aber drei Wege, SVN und GitLab zu verbinden.

## Empfehlung

Das Ziel ist die Migration nach Git (Variante 3). Die beiden anderen Varianten sind nur Uebergangsloesungen:

  1. Variante 3 (Migration nach Git): empfohlen, einmaliger Aufwand, danach keine Bruecke mehr.
  1. Variante 1 (SVN behalten, GitLab nur als CI-Server): nur als Uebergang, solange SVN noch gebraucht wird.
  1. Variante 2 (nach Git spiegeln): nur als Bruecke, der Rueckweg ist fragil.

| Variante | Quelle | Aufwand | Einstufung |
|----------|--------|---------|------------|
| 3. Nach Git migrieren | Git | hoeher (einmalig) | empfohlen (Ziel) |
| 1. SVN behalten, GitLab nur als CI-Server | SVN | gering | nur Uebergang |
| 2. Nach Git spiegeln (git-svn) | SVN, Kopie in Git | mittel | nur Bruecke |

## Variante 3: Nach Git migrieren (empfohlen)

Mit `git svn clone`, `svn2git` oder `reposurgeon` uebernimmst du die Historie samt Branches und Tags:

```
git svn clone --stdlayout --authors-file=authors.txt https://svn.example.com/repo repo-git
```

Plane ein Authors-Mapping (`authors.txt`, Zeilen wie `svnuser = Vorname Nachname <mail@example.com>`) ein, damit die Committer sauber zugeordnet werden.

Danach pushst du das Repository nach GitLab und brauchst keine Bruecke mehr.

## Variante 1: SVN als Quelle, GitLab nur als CI-Server (nur Uebergang)

Geeignet, solange SVN noch gebraucht wird. Plane parallel die Migration (Variante 3).

Du legst ein GitLab-Projekt an, das nur die `.gitlab-ci.yml` enthaelt. Der Job holt den Code per `svn checkout`.
Ausgeloest wird die Pipeline durch einen SVN post-commit Hook, der die Pipeline Trigger API aufruft.

### Schritt 1: Trigger-Token anlegen

  1. Projekt oeffnen
  1. Settings > CI/CD > Pipeline trigger tokens
  1. Neuen Token anlegen und die Project-ID (Settings > General) notieren

### Schritt 2: CI/CD-Variablen anlegen

Settings > CI/CD > Variables (jeweils "Masked" aktivieren):

  1. `SVN_USER`
  1. `SVN_PASSWORD`

### Schritt 3: .gitlab-ci.yml

```
build:
  image: alpine:3.20
  before_script:
    - apk add --no-cache subversion
  script:
    - svn checkout --non-interactive --username "$SVN_USER" --password "$SVN_PASSWORD" -r "$SVN_REV" https://svn.example.com/repo/trunk src
    - cd src
    - ./build.sh
```

`SVN_REV` kommt vom Hook. Beim manuellen Start der Pipeline ueber die Oberflaeche setzt du die Variable selbst (oder nutzt `HEAD` als Fallback).

### Schritt 4: post-commit Hook auf dem SVN-Server

Datei `hooks/post-commit` im SVN-Repository (ausfuehrbar machen mit `chmod +x`):

```
#!/bin/sh
REPO="$1"
REV="$2"
curl -s -X POST \
  -F token=$TRIGGER_TOKEN \
  -F ref=main \
  -F "variables[SVN_REV]=$REV" \
  https://gitlab.com/api/v4/projects/<PROJECT_ID>/trigger/pipeline
```

`TRIGGER_TOKEN` setzt du im Hook-Skript oder in der Umgebung des SVN-Servers.

### Hinweise

  1. Ist der SVN-Server nicht aus dem Internet erreichbar, brauchst du einen eigenen Runner im internen Netz.
  1. Ist kein Hook moeglich, nimm eine Scheduled Pipeline (CI/CD > Schedules): Sie vergleicht per `svn info` die aktuelle Revision mit der zuletzt gebauten und baut nur bei Aenderung.
  1. Passwoerter nie in die `.gitlab-ci.yml` schreiben, immer als masked Variablen.

## Variante 2: Nach Git spiegeln (git-svn) (nur Bruecke)

Ein Cronjob oder eine Scheduled Pipeline fuehrt aus:

```
git svn fetch
git push gitlab refs/remotes/origin/trunk:refs/heads/main
```

Danach laeuft die CI ganz normal auf dem Git-Repository in GitLab.

Der Rueckweg mit `git svn dcommit` ist fragil. Die Variante passt deshalb nur, wenn alle Entwickler weiter mit SVN arbeiten und die Spiegelung nur einseitig (SVN nach Git) ist.

## Teststand

Noch nicht auf gitlab.com getestet (Hook und Pipeline). Vor dem Einsatz in der Schulung mit einem SVN-Testrepository durchlaufen lassen.
