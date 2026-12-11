# YAML: Mehrzeilige Texte mit | und >

## Ziel

  * Den Unterschied zwischen `|` (literal) und `>` (folded) kennen
  * Wissen, wann man was in der `.gitlab-ci.yml` einsetzt
  * Die Steuerzeichen `-` und `+` (Chomping) verstehen

## Die Kurzfassung

![YAML: | gegen >](bilder/14-yaml-literal-folded.svg)

| Zeichen | Name | Zeilenumbrueche | Merksatz |
|---------|------|-----------------|----------|
| `\|` | literal | bleiben erhalten | "Pipe" = Rohr: der Text kommt genau so raus, wie er drinsteht |
| `>` | folded | werden durch ein Leerzeichen ersetzt | "Pfeil" = zusammenfalten: aus vielen Zeilen wird eine |

## Beispiel im Vergleich

Beide Bloecke haben den gleichen Inhalt:

```
literal: |
  zeile1
  zeile2

folded: >
  zeile1
  zeile2
```

Ergebnis, nachdem YAML den Text gelesen hat:

```
literal -> "zeile1\nzeile2\n"      (zwei Zeilen)
folded  -> "zeile1 zeile2\n"       (eine Zeile)
```

## Regeln fuer >

  * Eine **Leerzeile** wird zu einem echten Zeilenumbruch (Absatz)
  * Eine **staerker eingerueckte Zeile** behaelt ihren Zeilenumbruch und ihre Einrueckung

```
folded: >
  absatz1

  absatz2
```

Ergebnis: `"absatz1\nabsatz2\n"`

## Der letzte Zeilenumbruch (Chomping)

Ohne Zusatz haengt YAML genau **einen** Zeilenumbruch ans Ende. Das steuert man mit `-` und `+`:

| Schreibweise | Zeilenumbruch am Ende |
|--------------|-----------------------|
| `\|` oder `>` | genau einer (Standard, "clip") |
| `\|-` oder `>-` | keiner ("strip") |
| `\|+` oder `>+` | alle bleiben erhalten ("keep") |

```
a: |-
  x
```

Ergebnis: `"x"` (ohne Zeilenumbruch am Ende)

## Einsatz in der .gitlab-ci.yml

### Mehrzeiliges Skript mit |

```
job-literal:
  script:
    - |
      echo "Zeile 1"
      echo "Zeile 2"
      if [ "$CI_COMMIT_BRANCH" = "main" ]; then
        echo "Auf main"
      fi
```

Der ganze Block wird als **ein** Shell-Befehl an den Runner uebergeben. Das ist die richtige Wahl fuer
`if`, `for`, Here-Docs und alles, wo Zeilenumbrueche eine Bedeutung haben.

### Lange Befehlszeile mit >

```
job-folded:
  script:
    - >
      docker build
      --pull
      --tag "$CI_REGISTRY_IMAGE:$CI_COMMIT_SHORT_SHA"
      .
```

Das wird zu einer einzigen Zeile: `docker build --pull --tag "..." .`
Das ist praktisch, damit lange Befehle lesbar bleiben, ohne Backslash am Zeilenende.

## Stolperfallen

  * **Mit `>` nie mehrere Befehle untereinander schreiben.** Sie wuerden zu einer Zeile verschmolzen
    (`echo a echo b`). Dafuer `|` oder mehrere `- `-Eintraege nehmen.
  * **Fehlerpruefung bei `|`:** Der Runner prueft den Exit-Code pro `- `-Eintrag. Bei einem `|`-Block zaehlt
    nur der **letzte** Befehl. Schlaegt eine mittlere Zeile fehl, bleibt der Job gruen. Abhilfe: als erste
    Zeile `set -e` einfuegen oder die Befehle als einzelne `- `-Eintraege schreiben.
  * **Doppelpunkt am Zeilenanfang:** `- echo "Ergebnis: ok"` ist in YAML problematisch (`: ` wird als
    Schluessel gelesen). Mit `- |` oder Anfuehrungszeichen um den ganzen Befehl loest man das.
  * **Einrueckung:** Der Block endet, sobald eine Zeile weniger eingerueckt ist als die erste Zeile des Blocks.
    Tabs sind in YAML verboten, nur Leerzeichen.

## Faustregel

  * Zeilenumbrueche sollen bleiben (Skripte, Konfigdateien, Logs)? -> `|`
  * Nur zum Umbrechen langer Saetze oder Befehle im Editor? -> `>`
