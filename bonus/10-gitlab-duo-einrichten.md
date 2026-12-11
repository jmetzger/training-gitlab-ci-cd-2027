# GitLab Duo einrichten: Fix CI/CD Pipeline Flow aktivieren

![GitLab Duo repariert eine kaputte Pipeline](bilder/duo-fix-pipeline.svg)

## Hintergrund

GitLab Duo ist kein Schluesselwort in der `.gitlab-ci.yml`. Duo laeuft neben der Pipeline:
bei einer fehlgeschlagenen Pipeline kann der Flow "Fix CI/CD Pipeline" die Job-Logs lesen,
die Ursache suchen und einen Merge Request mit dem Fix anlegen.

Voraussetzungen:

  1. Ein Plan mit Duo (Premium/Ultimate oder Trial). Auf dem Free-Tier von gitlab.com meist nicht verfuegbar.
  1. Mindestens die Rolle Developer im Projekt.
  1. Ein Runner fuer das Projekt (Instance Runner oder eigener Runner), denn der Flow laeuft selbst auf einem Runner.

## Schritt 1: Gruppeneinstellung oeffnen

  1. Gruppe oeffnen (bei uns die Trial-Gruppe)
  1. Settings > GitLab Duo
  1. Im Kasten "Configuration" auf "Change configuration" klicken

## Schritt 2: Flow aktivieren

![Duo-Flow in der Gruppe einschalten](bilder/duo-einstellung.svg)

Standardmaessig ist nur "Code Review" angehakt. Der Flow, den wir brauchen, ist aus.
So sieht die Seite in der Oberflaeche aus:

![Foundational flows: Fix CI/CD Pipeline ist standardmaessig nicht angehakt](bilder/duo-foundational-flows.png)

  1. "Flow execution" muss eingeschaltet sein
  1. "Foundational flows" muss eingeschaltet sein
  1. Haken bei **Fix CI/CD Pipeline** setzen
  1. Ganz unten auf der Seite speichern

Die anderen Flows (SAST, Developer, Dependency Bump usw.) fuer diese Uebung ausgeschaltet lassen.
Jeder Flow kann GitLab Credits verbrauchen. Den Verbrauch zeigt Settings > GitLab Duo > "View usage dashboard".

Hinweis: Der Code-Review-Flow ist standardmaessig aktiv und kommentiert jeden neuen Merge Request automatisch.

## Schritt 3: Projekt mit absichtlichem Fehler

  1. Neues Projekt **in der Gruppe** anlegen (nicht im persoenlichen Namespace), z.B. `t-duo`:
     * In der Gruppe auf "New project" klicken, "Create blank project"
     * Bei "Project URL" muss die Gruppe als Namespace stehen
     * Die Einstellung aus Schritt 2 gilt nur fuer Projekte dieser Gruppe
  1. Datei `.gitlab-ci.yml` anlegen:

```
test:
  image: alpine:3.20
  script:
    - ech "hallo"
```

  1. Commit. Die Pipeline schlaegt fehl (`ech: not found`).

## Schritt 4: Fix per Duo anstossen

  1. Build > Pipelines > fehlgeschlagene Pipeline oeffnen
  1. Oben rechts auf "Fix pipeline with Duo" klicken
  1. Fortschritt unter AI > Sessions verfolgen
  1. Der Flow legt einen Merge Request mit dem Fix an. Diff lesen, bevor gemerged wird.
  1. Auf "Merge" klicken. Danach laeuft die Pipeline auf dem Zielbranch erneut und wird gruen.

Stolperfalle Draft: Hat die fehlgeschlagene Pipeline zu einem Merge Request gehoert, dessen Titel mit
`Draft:` beginnt, passierte nach dem Klick nichts. Es oeffnete sich nur das Panel rechts, aber der Flow lief nicht an.
Nach dem Entfernen von `Draft:` aus dem MR-Titel (oder "Mark as ready") und einem neuen Klick auf
"Fix pipeline with Duo" lief der Flow durch. Beim Testen auf gitlab.com (Trial) beobachtet; ob das Absicht oder
ein Fehler von Duo ist, ist nicht geklaert.

Wenn der Button fehlt: Pruefen, ob der Haken aus Schritt 2 gespeichert wurde, und ob unter
"Change configuration" die Option fuer Experiment and beta features eingeschaltet werden muss.

## Grenzen

  1. Es werden nur die letzten 150 KiB des Job-Logs ausgewertet.
  1. Eigene CI/CD-Variablen stehen in den Flow-Jobs nicht zur Verfuegung.
  1. Bei zu wenig Kontext oder sicherheitsrelevanten Fehlern schreibt der Flow nur einen Kommentar.
  1. Das Ergebnis immer lesen und verstehen: generierte Fixes koennen falsch sein.

## Aufraeumen

  1. Projekt `t-duo` loeschen (Settings > General > Advanced > Delete project)
  1. Haken bei "Fix CI/CD Pipeline" wieder entfernen, wenn der Flow nicht mehr gebraucht wird
