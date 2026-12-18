# Matrix: Einen Job mit mehreren Werten automatisch vervielfachen

![Matrix im Ueberblick: ohne und mit](bilder/18-matrix-ueberblick.svg)

## Ziel

  * Mit `parallel: matrix:` aus **einem** Job-Eintrag viele Jobs erzeugen
  * Den Unterschied zwischen Kreuzprodukt und gezielten Kombinationen kennen
  * Mit `needs` auf alle oder nur auf einzelne Matrix-Jobs warten
  * Einen Fehler in einer einzelnen Kombination erkennen

## Voraussetzung

  * Ein beliebiges Projekt auf gitlab.com mit Shared Runner (z.B. `pipeline-training` aus Block 2)
  * Grundwissen zu Jobs, Stages und `needs` (Seiten 01 und 04 in diesem Block)

## Hintergrund

  * Typischer Fall: derselbe Test soll mit **Python 3.11, 3.12 und 3.13** laufen
  * Ohne Matrix: drei fast gleiche Jobs kopieren und pflegen
  * Mit Matrix: ein Job-Eintrag, GitLab erzeugt daraus je Wert einen eigenen Job
  * Jeder erzeugte Job bekommt die Werte als **Variablen** (hier `VERSION`) und laeuft **parallel** zu den anderen
  * Der Name der Jobs wird automatisch gebildet: `test-python: [3.12]`

![Matrix: ein Eintrag, viele Jobs](bilder/17-matrix.svg)

## Schritt 1: Eine Variable, drei Jobs

  * **Build** -> **Pipeline editor**, Inhalt ersetzen:

```
test-python:
  image: python:$VERSION-alpine
  parallel:
    matrix:
      - VERSION: ["3.11", "3.12", "3.13"]
  script:
    - python --version
    - echo "Getestet mit Python $VERSION"
```

  * Committen und die Pipeline oeffnen
  * Ergebnis: drei Jobs, alle gruen

```
test-python: [3.11]
test-python: [3.12]
test-python: [3.13]
```

  * Die Version steht in Anfuehrungszeichen, sonst wird `3.10` als Zahl `3.1` gelesen

## Schritt 2: Zwei Variablen ergeben ein Kreuzprodukt

  * Datei ersetzen:

```
test-python:
  image: python:$VERSION-$VARIANTE
  parallel:
    matrix:
      - VERSION: ["3.12", "3.13"]
        VARIANTE: ["alpine", "slim"]
  script:
    - python --version
    - echo "Python $VERSION, Image-Variante $VARIANTE"
```

  * Ergebnis: **2 x 2 = 4 Jobs**, jede Kombination genau einmal

```
test-python: [3.12, alpine]
test-python: [3.12, slim]
test-python: [3.13, alpine]
test-python: [3.13, slim]
```

  * Merkregel: Die Anzahl der Jobs ist das Produkt der Wertelisten. Drei Variablen mit je 5 Werten ergeben schon 125 Jobs
  * Grenze: maximal **200 Jobs** pro Matrix

## Schritt 3: Nur bestimmte Kombinationen

  * Man will nicht immer alle Kombinationen. Dann gibt es **mehrere Eintraege** in der Matrix; jeder Eintrag bildet sein eigenes Kreuzprodukt
  * Eintrag fuer Eintrag zusammengezaehlt, nicht ueber alle hinweg

```
test-gezielt:
  image: python:$VERSION-alpine
  parallel:
    matrix:
      - VERSION: ["3.11", "3.12"]
        MODUS: ["schnell"]
      - VERSION: ["3.13"]
        MODUS: ["schnell", "gruendlich"]
  script:
    - echo "Python $VERSION im Modus $MODUS"
```

  * Ergebnis: 2 + 2 = **4 Jobs**

```
test-gezielt: [3.11, schnell]
test-gezielt: [3.12, schnell]
test-gezielt: [3.13, schnell]
test-gezielt: [3.13, gruendlich]
```

  * Der gruendliche Modus laeuft hier nur mit der neuesten Version

## Schritt 4: Matrix mit Build davor und needs

  * Praxisnah: erst bauen, dann auf mehreren Versionen testen, dann zusammenfassen
  * Datei ersetzen:

```
stages:
  - build
  - test
  - report

build-app:
  stage: build
  image: alpine:3.20
  script:
    - |
      cat > app.py <<'PY'
      import sys
      befehl = "start"
      match befehl:
          case "start":
              print("App laeuft mit Python", sys.version.split()[0])
          case _:
              print("unbekannt")
      PY
  artifacts:
    paths:
      - app.py

test-python:
  stage: test
  image: python:$VERSION-alpine
  needs:
    - build-app
  parallel:
    matrix:
      - VERSION: ["3.10", "3.12", "3.13"]
  script:
    - python app.py

nur-neueste:
  stage: report
  image: alpine:3.20
  needs:
    - job: test-python
      parallel:
        matrix:
          - VERSION: "3.13"
  script:
    - echo "Nur auf test-python 3.13 gewartet"

alle:
  stage: report
  image: alpine:3.20
  needs:
    - test-python
  script:
    - echo "Alle Matrix-Jobs gruen"
```

  * Zwei Arten, auf eine Matrix zu warten:
    * `needs: - test-python` wartet auf **alle** erzeugten Jobs
    * `needs: - job: test-python` mit `parallel: matrix:` wartet nur auf die genannte **Kombination**
  * Der Artefakt `app.py` aus dem Build wird in jeden Matrix-Job geladen (durch `needs`)
  * Ergebnis: alle Jobs gruen

## Schritt 5: Fehlerfall, eine Kombination faellt durch

  * Ersetze in der Matrix `"3.10"` durch `"3.9"`:

```
  parallel:
    matrix:
      - VERSION: ["3.9", "3.12", "3.13"]
```

  * Das `match`-Statement gibt es erst ab Python 3.10
  * Ergebnis (so getestet):

```
build-app              success
test-python: [3.9]     failed
test-python: [3.12]    success
test-python: [3.13]    success
nur-neueste            success    <- wartet nur auf 3.13
alle                   skipped    <- wartet auf alle, ein Job ist rot
```

  * Im Log von `test-python: [3.9]`:

```
  File "/builds/.../app.py", line 3
    match befehl:
          ^
SyntaxError: invalid syntax
```

  * Genau dafuer ist die Matrix da: sie zeigt, **welche** Version nicht mehr unterstuetzt wird
  * Die anderen Kombinationen laufen trotzdem zu Ende, die Matrix bricht nicht ab
  * Der Job `alle` wird uebersprungen, weil eine seiner Voraussetzungen fehlschlug
  * Fix: Python 3.9 aus der Matrix nehmen (oder den Code anpassen) und neu committen
  * Alternative, wenn eine Version nur beobachtet werden soll: `allow_failure: true` am Job (gilt dann fuer alle Kombinationen)

## Wichtige Hinweise

| Thema | Aussage |
|-------|---------|
| Variablennamen | Beliebig, nur Grossbuchstaben und Unterstrich ueblich |
| Werte | Strings in Anfuehrungszeichen, besonders Versionsnummern |
| Job-Namen | `name: [wert1, wert2]`, die Reihenfolge entspricht der Reihenfolge der Variablen |
| Limit | Maximal 200 Jobs pro Matrix |
| Parallelitaet | Wie viele Jobs gleichzeitig laufen, bestimmt der Runner (`concurrent`), nicht die Matrix |
| Rules | `rules:` am Job gilt fuer alle erzeugten Jobs |
| Anderes Muster | `parallel: 5` (nur eine Zahl) startet 5 gleiche Jobs mit `CI_NODE_INDEX` und `CI_NODE_TOTAL`, z.B. zum Aufteilen von Tests |

## Aufraeumen

  * Nichts zu loeschen, die Pipeline-Datei kann bleiben oder auf den vorherigen Stand zurueckgesetzt werden

## Zusammenfassung

| Wunsch | Loesung |
|--------|---------|
| Dasselbe auf mehreren Versionen testen | `parallel: matrix:` mit einer Variable |
| Alle Kombinationen mehrerer Variablen | Eine Matrix mit mehreren Variablen (Kreuzprodukt) |
| Nur ausgewaehlte Kombinationen | Mehrere Eintraege in der Matrix |
| Auf alle Matrix-Jobs warten | `needs: - jobname` |
| Nur auf eine Kombination warten | `needs: - job: jobname` mit `parallel: matrix:` |
