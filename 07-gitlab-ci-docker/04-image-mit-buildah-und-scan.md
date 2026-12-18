# GitLab CI/CD - Image mit Buildah bauen und mit einer Catalog-Component scannen

![Image mit Buildah bauen und scannen](bilder/image-mit-buildah-und-scan.svg)

## Ziel

  * Ein Docker-Image **ohne Docker-Daemon und ohne Kaniko** bauen (Buildah)
  * Das Image in die GitLab Container Registry pushen
  * Das Image mit einer **Component aus dem GitLab CI/CD Catalog** auf Schwachstellen scannen
  * Die Pipeline rot werden lassen, wenn kritische Schwachstellen gefunden werden (Gate)

## Hintergrund (Walkthrough)

| Begriff | Bedeutung |
|---------|-----------|
| Buildah | Baut Images aus einem normalen `Dockerfile`, ohne Daemon und ohne root. Kaniko ist von Google archiviert (keine Updates mehr), Buildah ist der naheliegende Ersatz |
| CI/CD Catalog | Sammlung veroeffentlichter **Components** (wiederverwendbare Pipeline-Bausteine), zu finden unter **Explore > CI/CD Catalog** |
| Component | Wird mit `include: component: <pfad>@<version>` eingebunden und ueber `inputs:` parametriert |
| Container Scanning | Prueft die Pakete im fertigen Image auf bekannte Schwachstellen (CVEs) |

Wir nehmen `gitlab.com/components/container-scanning`. Sie wird von GitLab selbst gepflegt und nutzt intern Trivy.

Wichtig: Die Component **meldet nur**. Sie hat `allow_failure: true`, der Job bleibt auch bei Funden gruen. Damit die Pipeline wirklich stoppt, ergaenzen wir in Schritt 3 einen eigenen Job (Gate).

## Voraussetzung

  * Ein leeres Projekt (z.B. `buildah-scan`), Visibility: public
  * Kein eigener Runner noetig, der Shared Runner von gitlab.com reicht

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

## Schritt 2: Bauen mit Buildah und scannen mit der Component

Datei `.gitlab-ci.yml`:

```
stages:
  - build
  - test

variables:
  IMAGE: $CI_REGISTRY_IMAGE:$CI_COMMIT_SHORT_SHA

build-image:
  stage: build
  image: quay.io/buildah/stable:latest
  variables:
    STORAGE_DRIVER: vfs
    BUILDAH_ISOLATION: chroot
  script:
    - buildah login -u "$CI_REGISTRY_USER" -p "$CI_JOB_TOKEN" "$CI_REGISTRY"
    - buildah build -t "$IMAGE" .
    - buildah push "$IMAGE"

include:
  - component: gitlab.com/components/container-scanning/container-scanning@5.2.0
    inputs:
      cs_image: $IMAGE
```

Was passiert hier:

  * `STORAGE_DRIVER: vfs` und `BUILDAH_ISOLATION: chroot`: Buildah laeuft damit im Job-Container ohne Zusatzrechte (kein Overlay-Mount, kein neuer Namespace)
  * `$CI_JOB_TOKEN` reicht zum Pushen in die Registry des eigenen Projekts
  * Die Component legt den Job `container_scanning` in die Stage `test` und scannt das Image aus `cs_image`
  * `@5.2.0` ist die Version der Component. Wie bei `ref: v1.0.0` aus Block 6 gilt: feste Version, kein `~latest`

## Schritt 3: Gate: Pipeline bei kritischen Funden stoppen

Ergaenze in der `stages:`-Liste `- gate` und haenge diesen Job an die Datei an:

```
scan-gate:
  stage: gate
  image: alpine:3.20
  needs:
    - job: container_scanning
      artifacts: true
  script:
    - apk add --no-cache jq
    - 'jq -r ".vulnerabilities | group_by(.severity) | map(\"\(.[0].severity): \(length)\") | .[]" gl-container-scanning-report.json'
    - 'N=$(jq "[.vulnerabilities[] | select(.severity == \"Critical\")] | length" gl-container-scanning-report.json)'
    - 'echo "Critical-Funde: $N"'
    - 'test "$N" -eq 0'
```

Die Component schreibt ihren Report in `gl-container-scanning-report.json`. Das Gate holt ihn ueber `needs: ... artifacts: true` und zaehlt die Funde mit `jq`. Bei mehr als 0 Critical-Funden endet `test` mit Exit-Code 1 und der Job wird rot.

## Schritt 4: Pipeline ansehen

**Build > Pipelines**: drei Jobs, alle gruen.

| Job | Was du im Log siehst |
|-----|----------------------|
| `build-image` | `Successfully tagged registry.gitlab.com/.../buildah-scan:<hash>`, danach `Writing manifest to image destination` |
| `container_scanning` | Eine Tabelle mit den Funden (Status, Schweregrad, Paket, Version) und `Scanning container from registry ... with ... Trivy Version` |
| `scan-gate` | Die Zahl der Funde je Schweregrad und `Critical-Funde: 0` |

Beim Stand vom 18.12.2026 hatte `nginx:alpine` 19 Funde (9 High, 7 Medium, 3 Low), aber keinen Critical. Die Zahlen aendern sich taeglich, weil neue CVEs bekannt werden.

Das gebaute Image liegt unter **Deploy > Container Registry**. Den Report findest du am Job `container_scanning` unter **Job artifacts > Browse** (`gl-container-scanning-report.json`).

## Schritt 5: Fehlerfall: altes Basis-Image

Lege einen Branch `alt` an und aendere im `Dockerfile` die erste Zeile:

```
FROM nginx:1.14-alpine
```

Committe auf den Branch. Ergebnis:

  * `build-image` und `container_scanning` bleiben gruen (die Component meldet nur)
  * `scan-gate` wird **rot**: `Critical-Funde: 5`, `Job failed: exit code 1`

Damit ist klar: Die Component liefert die Daten, ueber das Gate entscheidest **du**, ab wann die Pipeline stoppt (nur Critical, High und Critical, bestimmte CVEs ausnehmen ...).

## Hinweise

  * **Buildah statt Docker-in-Docker**: kein `services: docker:dind`, kein privilegierter Container. Die Variante hier laeuft auf den Shared Runnern von gitlab.com
  * `vfs` ist langsamer als Overlay und braucht mehr Platz. Fuer kleine Images unkritisch, bei grossen Images dauert der Build laenger
  * Auf **Premium/Ultimate** zeigt GitLab die Funde zusaetzlich im Security-Reiter der Pipeline und im Vulnerability Report. Im Free-Tarif gibt es Log und Artefakt (so getestet)
  * Andere Components findest du im Catalog ueber die Suche (`trivy`, `container scanning`). Vor dem Einsatz Version, Pflege und Inputs ansehen. Verifizierte oder von GitLab gepflegte Components sind vorzuziehen
  * Die Component laedt ihr Analyzer-Image von `registry.gitlab.com`. In einem Netz ohne Zugang dorthin muss sie ueber `inputs: analyzer_image` auf eine eigene Registry zeigen
  * Das gleiche Prinzip (Trivy, nur ohne Catalog) zeigt `bonus/07-image-scan-trivy.md`

## Aufraeumen

Deploy > Container Registry: Repository loeschen (optional). Den Branch `alt` loeschen.
