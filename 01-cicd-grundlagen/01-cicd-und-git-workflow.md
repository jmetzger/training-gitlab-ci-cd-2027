# CI/CD und der Git Workflow

![CI/CD auf einen Blick](bilder/cicd-ueberblick.svg)

## Continuous Integration (CI)

Jede Aenderung wird **sofort und automatisch** gebaut und getestet.

  * Entwickler pushen oft und in kleinen Schritten
  * Die Pipeline meldet in Minuten: Geht noch alles?
  * Fehler werden gefunden, solange die Aenderung frisch ist

## Continuous Delivery und Continuous Deployment

| | Delivery | Deployment |
|---|----------|------------|
| Ergebnis | jederzeit **releasefaehig** | jederzeit **live** |
| Letzter Schritt in Produktion | bewusster **Klick** (manuell) | **automatisch** |
| Voraussetzung | gute Tests | sehr gute Tests, Monitoring, schnelles Zurueckrollen |

In GitLab ist der Unterschied eine Zeile: `when: manual` am Deploy-Job (siehe Block 3).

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
