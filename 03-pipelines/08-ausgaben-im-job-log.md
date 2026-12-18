# Ausgaben aus Skripten im Job-Log sehen

## Hintergrund

GitLab zeigt im Job-Log alles an, was ein Skript auf **stdout** oder **stderr** schreibt.
Dafuer ist nichts zu konfigurieren. Fehlt eine Ausgabe, hat das meist einen dieser Gruende:

![Was landet im Job-Log?](bilder/15-ausgaben-im-job-log.svg)

| Problem | Loesung |
|---------|---------|
| Skript schreibt nur in eine Logdatei | `tee` verwenden oder Datei mit `cat` ausgeben |
| Programm puffert die Ausgabe (z.B. Python) | `PYTHONUNBUFFERED: "1"` oder `python -u` |
| Man sieht nicht, welcher Befehl im Skript laeuft | `set -x` im Skript |

## Schritt 1: Projekt anlegen

In GitLab: **New project > Create blank project**, Name: `log-ausgaben`

Alle Dateien im Web-Editor anlegen (**Code > Repository**, dann **+ > New file**).

## Schritt 2: Skripte anlegen

Datei `hallo.sh`

```
#!/bin/sh
echo "1: normale Ausgabe (stdout)"
echo "2: Fehlermeldung (stderr)" >&2
echo "3: nur in die Datei" >> app.log
```

Datei `puffer.py`

```
import os
import time

print("Schritt A fertig")
print("Schritt B fertig")
time.sleep(5)

# Das Programm wird hart beendet (wie bei Speichermangel)
os.kill(os.getpid(), 9)
```

## Schritt 3: Pipeline anlegen

Datei `.gitlab-ci.yml`

```
default:
  image: python:3.12-alpine

direkt:
  script:
    - sh hallo.sh

python-gepuffert:
  script:
    - python puffer.py
  allow_failure: true

python-ungepuffert:
  variables:
    PYTHONUNBUFFERED: "1"
  script:
    - python puffer.py
  allow_failure: true
```

## Schritt 4: Job-Logs vergleichen

**Build > Pipelines**, dann die drei Jobs nacheinander oeffnen.

Job `direkt`:

```
$ sh hallo.sh
1: normale Ausgabe (stdout)
2: Fehlermeldung (stderr)
```

Zeile 3 fehlt: sie steht nur in der Datei `app.log`.

Die Zeilen 1 und 2 koennen auch in umgekehrter Reihenfolge erscheinen: stdout und stderr
sind getrennte Kanaele.

Job `python-gepuffert`: Zwischen `$ python puffer.py` und der Fehlermeldung steht **nichts**.
Die beiden `print` lagen noch im Puffer, als das Programm beendet wurde.

Job `python-ungepuffert`:

```
$ python puffer.py
Schritt A fertig
Schritt B fertig
```

Beide Python-Jobs sind absichtlich rot (mit `allow_failure` als Warnung dargestellt).

## Schritt 5: Ausgaben aus der Logdatei sichtbar machen

In der `.gitlab-ci.yml` diese beiden Jobs ergaenzen:

```
default:
  image: python:3.12-alpine

direkt:
  script:
    - dos2unix hallo.sh
    - sh hallo.sh
# artifacts -> wird nach artifacts geschrieben 
  artifacts:
    when: always
    paths:
      - app.log


python-gepuffert:
  script:
    - python puffer.py
  allow_failure: true

python-ungepuffert:
  variables:
    PYTHONUNBUFFERED: "1"
  script:
    - python puffer.py
  allow_failure: true


mit-tee:
  script:
    - 'echo "Build laeuft" | tee -a app.log'
    - cat app.log

logdatei-immer:
  script:
    - dos2unix hallo.sh # falls falsche Zeilenende hier drin sind 
    - sh hallo.sh
    - exit 1
  after_script:
    - echo "--- Inhalt app.log ---"
    - cat app.log
  allow_failure: true
  needs: 
    - direkt # wichtig, sonst kann es passieren, dass diese job vor dem anderen ausgeführt wird
             # das wollen wir in der Übung nicht 

```

  * `tee -a` schreibt gleichzeitig ins Job-Log **und** in die Datei
  * `after_script` laeuft auch, wenn `script` fehlschlaegt
  * `artifacts` mit `when: always`: die Datei kann man rechts im Job herunterladen (**Job artifacts**)

Soll auch stderr in die Datei: `./build.sh 2>&1 | tee build.log`

**Achtung bei `tee`:** Ohne `pipefail` zaehlt nur der Exit-Code von `tee`, der Job bleibt gruen,
obwohl das Skript fehlschlaegt. Der GitLab Runner schaltet `pipefail` in der Job-Shell ein.
Steht die Pipe aber **innerhalb** eines eigenen Skripts, schreibt man dort `set -eo pipefail` an den Anfang.
Nur `set -o pipefail` reicht nicht: ohne `-e` laeuft das Skript weiter und der Job bleibt gruen.

## Schritt 6: Befehle im Skript mitschreiben

GitLab zeigt nur die Zeilen aus `script:` an (hier `$ sh hallo.sh`), nicht die Befehle
**im** Skript. In `hallo.sh` als zweite Zeile einfuegen:

```
set -x
```

Im Job `direkt` steht jetzt vor jeder Ausgabe der ausgefuehrte Befehl mit einem `+` davor.

**Achtung:** `set -x` kann auch Passwoerter und Tokens ins Log schreiben.

## Zusammenfassung

| Situation | Loesung |
|-----------|---------|
| `echo`, `print`, `System.out.println` | erscheint automatisch |
| Ausgabe geht in eine Datei | `tee`, oder `cat` im `after_script` |
| Python-Ausgaben fehlen oder kommen spaet | `PYTHONUNBUFFERED: "1"` |
| Java: Logger schreibt nur in Datei | Console-Appender konfigurieren |
| Befehle im Skript sehen | `set -x` |
| Sehr viel Ausgabe (Log wird abgeschnitten) | in Datei schreiben und als Artefakt sichern |
