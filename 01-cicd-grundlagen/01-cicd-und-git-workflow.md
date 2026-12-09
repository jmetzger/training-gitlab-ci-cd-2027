# CI/CD und der Git Workflow

![CI/CD auf einen Blick](bilder/cicd-ueberblick.svg)

## Die Begriffe im Vergleich

| Begriff | Frage, die er beantwortet | Was passiert | Wer loest es aus |
|---------|---------------------------|--------------|------------------|
| **Continuous Integration (CI)** | Laesst sich die Aenderung bauen, und funktioniert sie noch? | Code bauen, Tests laufen lassen, Image oder Artefakt erzeugen | automatisch bei jedem Push |
| **Continuous Delivery (CD)** | Ist das Ergebnis jederzeit bereit fuer die Produktion? | Das Ergebnis wird automatisch auf Testing und Staging ausgerollt. Nach Produktion geht es per **Klick** | Pipeline bis Staging, dann ein Mensch |
| **Continuous Deployment (CD)** | Geht jede gruene Aenderung sofort live? | Wie Delivery, aber auch Produktion **ohne Klick** | komplett automatisch |

Beide "CD" teilen sich die Abkuerzung. Der einzige Unterschied ist der letzte Schritt: **Klick oder kein Klick**.

## Kleine Begriffe, die staendig vorkommen

| Begriff | Bedeutung |
|---------|-----------|
| Pipeline | Die ganze Kette von Schritten, von Commit bis Deployment |
| Stage | Ein Abschnitt der Pipeline (z. B. build, test, deploy). Die Jobs einer Stage laufen parallel |
| Job | Ein einzelner Schritt mit Skript, z. B. "Tests ausfuehren" |
| Build | Aus dem Quellcode etwas Lauffaehiges machen (kompilieren, Image bauen) |
| Artefakt / Image | Das Ergebnis des Builds. Wird **einmal** gebaut und dann unveraendert ausgerollt |
| Umgebung (Environment) | Ein Ziel fuer das Ausrollen: Testing, Staging, Produktion |
| Deployment | Das Ausrollen eines Ergebnisses auf eine Umgebung |
| Release | Eine freigegebene, benannte Version (z. B. 1.4.0) |

## Beispiel: Eine Aenderung von Anfang bis Ende

  1. Du pushst eine Aenderung. **CI** startet: bauen, testen, Image `app:1.4.0` erzeugen.
  2. Alles gruen: Das Image wird auf **Testing** ausgerollt, danach auf **Staging** (Kopie der Produktion).
  3. **Delivery:** Die Pipeline wartet. Ein Mensch klickt auf "Deploy to production".
  4. **Deployment:** Es gibt keinen Klick. Nach Staging geht dasselbe Image direkt nach Produktion.

Dasselbe Image wandert durch alle Umgebungen. Es wird nie pro Umgebung neu gebaut, sonst testet man etwas anderes, als man ausliefert.

## Der Git Workflow

![Git Workflow mit Feature-Branch](bilder/git-workflow.svg)

  1. Von `main` einen **Feature-Branch** abzweigen
  2. Committen und pushen: bei jedem Push laeuft die Pipeline
  3. **Merge Request** oeffnen
  4. Review und gruene Pipeline sind Pflicht
  5. Mergen: `main` bekommt die Aenderung, dort laeuft die Pipeline erneut, danach der Deploy

Gesichert wird das in GitLab ueber **geschuetzte Branches** (Settings > Repository > Protected branches)
und die Regel "Pipelines must succeed" (Settings > Merge requests).

## Was GitLab dafuer mitbringt

| Baustein | Aufgabe |
|----------|---------|
| Repository | Code, Branches, Merge Requests |
| `.gitlab-ci.yml` | beschreibt die Pipeline im Repository (Block 2 und 3) |
| Runner | fuehrt die Jobs aus (Block 4) |
| Registry | legt Artefakte und Images ab (Block 5 und 7) |
| Environments | zeigt, was wo laeuft (Block 7) |

## Fragen an die Teilnehmer

  * Wie kommt eure Aenderung heute in Produktion? Wer klickt wo?
  * Was dauert am laengsten: Bauen, Testen oder Freigeben?
  * Wuerdet ihr einen gruenen Commit ohne Klick live schalten? Was fehlt dafuer?
