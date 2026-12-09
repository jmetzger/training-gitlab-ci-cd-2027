# Artefakte, Cache und Package Registry

![Artefakt, Cache und Package Registry](bilder/artefakt-cache-registry.svg)

## Ziel

  * Dateien zwischen Jobs weitergeben (**Artefakte**)
  * Wiederkehrende Downloads beschleunigen (**Cache**)
  * Ein Ergebnis dauerhaft ablegen (**Package Registry**)

## Hintergrund (Walkthrough)

Jeder Job startet in einer frischen Umgebung. Was ein Job erzeugt, ist danach weg,
es sei denn, man sagt GitLab ausdruecklich, was bleiben soll.

| | Artefakt | Cache |
|---|----------|-------|
| Zweck | **Ergebnis** eines Jobs, das andere Jobs oder Menschen brauchen | **Beschleuniger** fuer wiederkehrende Downloads |
| Beispiele | gebaute Datei, Testbericht | Maven-/npm-/pip-Pakete |
| Zuverlaessigkeit | wird garantiert an Folge-Jobs gegeben | "kann da sein, muss aber nicht" |
| Lebensdauer | `expire_in`, danach geloescht | bis er ersetzt oder geleert wird |
| Download im Browser | ja | nein |
| Schluesselwort | `artifacts:` | `cache:` |

Faustregel: Ein Job **braucht** das Ergebnis? Artefakt. Der Job ist **ohne** nur langsamer? Cache.

## Voraussetzung

  * Projekt `pipeline-training` aus Block 2

## Schritt 1: Pipeline mit vier Jobs

  * **Build** -> **Pipeline editor**, Inhalt ersetzen:

```
stages:
  - build
  - test
  - publish

build-job:
  stage: build
  script:
    - mkdir -p build
    - echo "Version 1.0.$CI_PIPELINE_ID" > build/version.txt
    - echo "gebaut am $(date)" > build/info.txt
    - ls -la build
  artifacts:
    paths:
      - build/
    expire_in: 1 hour

test-job:
  stage: test
  script:
    - echo "Der Test liest das Artefakt aus dem build-job"
    - cat build/version.txt
    - test -s build/version.txt

cache-job:
  stage: test
  cache:
    key: demo-cache
    paths:
      - .cache/
  script:
    - |
      if [ -f .cache/daten.txt ]; then
        echo "Cache-Treffer: Daten sind schon da"
      else
        echo "Cache leer, hole Daten (dauert 20 Sekunden) ..."
        sleep 20
        mkdir -p .cache
        date > .cache/daten.txt
      fi
    - cat .cache/daten.txt

publish-job:
  stage: publish
  image: alpine:3.20
  script:
    - apk add --no-cache curl
    - 'curl --fail-with-body --header "JOB-TOKEN: $CI_JOB_TOKEN" --upload-file build/version.txt "$CI_API_V4_URL/projects/$CI_PROJECT_ID/packages/generic/demo-app/1.0.$CI_PIPELINE_ID/version.txt"'
```

  * Committen und die Pipeline abwarten. Alle vier Jobs werden gruen.

Hinweis zur `curl`-Zeile: Sie steht in einfachen Anfuehrungszeichen, weil sie `: ` enthaelt
(siehe Tipp "Stolperfalle Doppelpunkt" in der ersten Uebung).

Tipp: Im `cache-job` steht `- |`. Das ist YAML und sagt: Alles, was darunter eingerueckt steht,
ist **ein** Text, und die Zeilenumbrueche bleiben erhalten. GitLab fuehrt ihn als ein mehrzeiliges
Shell-Stueck aus. Das braucht man fuer `if/else` und Schleifen, die nicht ueber mehrere
Listeneintraege verteilt werden koennen.

```
script:
  - |
    if [ -f .cache/daten.txt ]; then
      echo "Cache-Treffer"
    else
      echo "Cache leer"
    fi
  - cat .cache/daten.txt
```

Scheitert ein Befehl im Block, bricht der Job dort ab (so getestet, auch ohne `set -e`).

## Schritt 2: Artefakte

  * Im Log von `test-job` steht:

```
Downloading artifacts for build-job (...)...
Downloading artifacts from coordinator... ok
$ cat build/version.txt
Version 1.0.<Pipeline-ID>
```

  * `test-job` hat die Dateien aus `build/` automatisch bekommen, ohne dass wir etwas dafuer tun mussten.
    Standardmaessig erhalten Jobs die Artefakte **aller frueheren Stages**.
  * Im Browser: **Build** -> **Jobs** -> `build-job` oeffnen. Rechts siehst du **Job artifacts**
    mit **Download** und **Browse**. Dort liegen `version.txt` und `info.txt`.
  * `expire_in: 1 hour` heisst: nach einer Stunde loescht GitLab die Dateien. Ohne Angabe gilt
    der Standard des Servers (auf gitlab.com 30 Tage).

## Schritt 3: Cache

  * Schaue in das Log von `cache-job`. Beim **ersten** Lauf steht dort:

```
Checking cache for demo-cache-protected...
Failed to extract cache
Cache leer, hole Daten (dauert 20 Sekunden) ...
```

    "Failed to extract cache" ist beim ersten Mal normal, es gibt ja noch keinen Cache.

  * Starte die Pipeline ein **zweites Mal**: **Build** -> **Pipelines** -> **New pipeline** -> `main`
  * Im Log von `cache-job` steht jetzt:

```
Checking cache for demo-cache-protected...
Successfully extracted cache
Cache-Treffer: Daten sind schon da
```

  * Der Job ist deutlich schneller (im Test: etwa 48 Sekunden beim ersten Lauf, 26 Sekunden beim zweiten)

Dass der Schluessel `demo-cache-protected` heisst, ist Absicht: Auf geschuetzten Branches wie `main`
haengt GitLab `-protected` an, damit Feature-Branches keine Caches der Hauptlinie ueberschreiben.

### Schluessel (key)

  * `key: demo-cache` heisst: ein fester Cache fuer alles
  * Besser, damit der Cache bei geaenderten Abhaengigkeiten erneuert wird:

```
cache:
  key:
    files:
      - package-lock.json
  paths:
    - .npm/
```

  * Aendert sich die Datei `package-lock.json`, entsteht automatisch ein neuer Cache

### Was cached man in der Praxis?

Egal in welcher Sprache: das Verzeichnis, in das der Paketmanager herunterlaedt.
Es muss **im Projektverzeichnis** liegen, sonst kann GitLab es nicht cachen.

| Werkzeug | Verzeichnis | Wie ins Projekt legen |
|----------|-------------|-----------------------|
| Maven | `.m2/repository` | `-Dmaven.repo.local=$CI_PROJECT_DIR/.m2/repository` |
| Gradle | `.gradle/` | `GRADLE_USER_HOME: $CI_PROJECT_DIR/.gradle` |
| npm | `.npm/` | `npm ci --cache .npm` |
| pip | `.cache/pip` | `PIP_CACHE_DIR: $CI_PROJECT_DIR/.cache/pip` |

## Schritt 4: Package Registry

  * Der `publish-job` hat die Datei `version.txt` in die **Package Registry** hochgeladen
  * Ansehen: **Deploy** -> **Package registry**
  * Dort steht das Paket `demo-app` in der Version `1.0.<Pipeline-ID>`
  * Mit jedem neuen Pipeline-Lauf kommt eine neue Version dazu

Warum braucht der Job keine Zugangsdaten? `CI_JOB_TOKEN` ist ein kurzlebiger Token, den GitLab
fuer jeden Job automatisch erzeugt. Er darf in das eigene Projekt schreiben.

### Wo landet die Datei?

In der **Package Registry deines Projekts**. Das ist ein Speicher, den GitLab bereitstellt und der zum Projekt gehoert.
Ein Paket hat einen Namen, darunter Versionen, und jede Version enthaelt eine oder mehrere Dateien:

| Teil der URL | In unserem Beispiel | Bedeutung |
|--------------|---------------------|-----------|
| `packages/generic` | `generic` | Pakettyp: beliebige Dateien |
| Paketname | `demo-app` | Name des Pakets |
| Version | `1.0.<Pipeline-ID>` | Pro Lauf eine neue Version |
| Dateiname | `version.txt` | Name der Datei in der Registry |

Im Test lag dort `demo-app` in der Version `1.0.3174713404` mit der Datei `version.txt` (23 Bytes).

### Was steht in der curl-Zeile?

| Teil | Bedeutung |
|------|-----------|
| `--upload-file build/version.txt` | Diese Datei wird hochgeladen |
| `--header "JOB-TOKEN: $CI_JOB_TOKEN"` | So weist sich der Job aus |
| `--fail-with-body` | Bei einem HTTP-Fehler endet `curl` mit Fehlercode, der Job wird rot |
| `$CI_API_V4_URL/projects/$CI_PROJECT_ID/packages/generic/...` | Adresse in der Registry deines Projekts |

### Was kann man ablegen?

  * Beim Typ `generic`: beliebige Dateien, z.B. eine gebaute `.jar`, ein ZIP, ein Installer oder ein Testbericht.
    Mehrere Dateien pro Version gehen mit mehreren `curl`-Aufrufen und verschiedenen Dateinamen.
  * GitLab hat ausserdem eigene Registries fuer Maven, npm, PyPI, NuGet, Helm und weitere
    (in dieser Uebung nicht benutzt).
  * Container-Images liegen in einer eigenen Registry: **Deploy** -> **Container Registry**.

Das Gegenstueck zu Artefakten: Artefakte laufen ab (`expire_in`), ein Paket in der Registry bleibt,
bis man es loescht. Fuer "Release-Dateien", die dauerhaft abrufbar sein sollen, ist die Registry richtig.

## Zusammenfassung

| Aufgabe | Mittel |
|---------|--------|
| Ergebnis an den naechsten Job geben | `artifacts: paths:` |
| Artefakt nach Zeit loeschen | `expire_in:` |
| Downloads beschleunigen | `cache: key:, paths:` |
| Cache bei neuen Abhaengigkeiten erneuern | `key: files:` |
| Ergebnis dauerhaft ablegen | Package Registry mit `CI_JOB_TOKEN` |

## Aufraeumen

  * **Deploy** -> **Package registry**: nicht mehr benoetigte Pakete loeschen
  * Den Cache leeren: **Build** -> **Pipelines** -> **Clear runner caches**
