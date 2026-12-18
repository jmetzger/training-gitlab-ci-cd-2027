# GitLab Duo: Foundational Agents und Foundational Flows

![Agent oder Flow](bilder/duo-agents-und-flows.svg)

## Hintergrund

Die GitLab Duo Agent Platform kennt zwei Ebenen, die oft durcheinander geraten:

  * **Foundational Agents**: spezialisierte Assistenten im **Chat**. Du fragst, der Agent antwortet mit Fachwissen (z.B. CI Expert fuer Pipelines).
  * **Foundational Flows**: vorgefertigte **Ablaeufe**, bei denen ein oder mehrere Agenten zusammenarbeiten und selbststaendig auf einem Runner laufen (z.B. "Fix CI/CD Pipeline": Logs lesen, Ursache suchen, MR mit Fix anlegen).

"Foundational" heisst: von GitLab gebaut und gepflegt. Eigene Agenten und Flows kommen aus dem AI Catalog (siehe unten).

Beides ist **kein Schluesselwort in der `.gitlab-ci.yml`**, sondern laeuft neben der Pipeline (siehe [Duo einrichten](10-gitlab-duo-einrichten.md)). Aus einem Job heraus ruft man Duo ueber die CLI oder API (siehe [Jira-Trigger mit Duo](18-jira-trigger-mit-gitlab-duo.md)).

Stand dieser Seite: Inhalt aus der GitLab-Doku (docs.gitlab.com, gelesen am 2026-12-18). Nichts davon wurde in einem Konto ausprobiert. Namen, Menuepunkte und Tarife aendern sich oft: vor dem Kurs in der eigenen Gruppe nachsehen.

## Die 8 Foundational Agents

  | Agent | Zweck |
  |---|---|
  | CI Expert | GitLab-CI/CD-Pipelines erstellen, debuggen, optimieren |
  | Data Analyst | Plattformdaten analysieren und visualisieren |
  | Flow Creator | eigene Flows fuer den AI Catalog aus dem Chat erstellen |
  | Onboarding Agent | Einfuehrung in die Plattform, vom ersten Import bis Security und Compliance |
  | Permissions Assistant | passende Berechtigungen fuer einen Fine-grained Personal Access Token waehlen |
  | Planner | Unterstuetzung bei Produktmanagement und Planung |
  | Security Analyst | Security-Analyse und Schwachstellenmanagement |
  | Support Assistant | GitLab-Produktprobleme diagnostizieren und loesen |

  * Verfuegbar in der GitLab-Oberflaeche, in VS Code und in JetBrains-IDEs
  * Standardmaessig eingeschaltet
  * Ab GitLab 19.7 (auf GitLab.com) sind **neu veroeffentlichte** Agenten in Top-Level-Gruppen erst einmal aus und muessen von Hand eingeschaltet werden

## Die 12 Foundational Flows

  | Flow | Zweck |
  |---|---|
  | Developer | Issue in einen MR umwandeln oder Coding-Aufgabe erledigen |
  | Code Review | automatische Review-Analyse und Feedback im MR |
  | Fix CI/CD Pipeline | fehlgeschlagene Jobs diagnostizieren und reparieren |
  | Security Review | Business-Logic-Schwachstellen in MR-Aenderungen erkennen |
  | Recommend Reviewers | passende Reviewer fuer einen MR vorschlagen |
  | Generate Workplan | Workplan fuer ein Work Item entwerfen |
  | Software Development | in der IDE einen Plan erstellen und abarbeiten |
  | SAST False Positive Detection | falsch-positive SAST-Funde erkennen |
  | Secret False Positive Detection | falsch-positive Secret-Funde erkennen |
  | Resolve SAST Vulnerability | MRs zur Behebung von SAST-Schwachstellen (nur Ultimate) |
  | Agentic Breaking Change Resolution | Breaking Changes in Dependency-Update-MRs beheben |
  | Vulnerability Context Flow | Sicherheitskontext zur Priorisierung von Schwachstellen |

  * Die Uebersichtsseite nennt "Premium, Ultimate" als Tarif. Einzeln ausgewiesen ist nur "Resolve SAST Vulnerability" (Ultimate)
  * Flows laufen im Hintergrund auf einem Runner (Instance Runner oder eigener Runner)

## Wo finde ich die Agenten und Flows?

![Wo finde ich was](bilder/duo-wo-finden.svg)

### Einschalten (Gruppe)

  1. Top-Level-Gruppe oeffnen (Rolle **Owner**)
  1. Settings > GitLab Duo > **Change configuration**
  1. Unter **Agent and flow setup**: **Flow execution** und **Foundational flows** einschalten, die gewuenschten Flows ankreuzen
  1. Unter **Foundational agents**: die gewuenschten Agenten ankreuzen oder **Select all agents**
  1. **Save changes**

Schaltest du die Foundational Agents fuer die Top-Level-Gruppe aus, sind alle Agenten der Gruppe aus.

### Einschalten (Projekt, nur Flows)

  1. Projekt oeffnen (Rolle Maintainer oder Owner), die Gruppe muss Flow execution und Foundational flows schon erlaubt haben
  1. Settings > General > Abschnitt **GitLab Duo** aufklappen
  1. **GitLab Duo**, **Flow execution** und **Allow foundational flows** einschalten
  1. **Save changes**

Beim Ausschalten eines Flows werden seine Automationen geloescht und der Service-Account wird aus den Projekten entfernt.

### Auf Self-Managed

Statt der Gruppe stellt der Administrator unter **Admin > GitLab Duo > Change configuration** ein.

### Laufende Flows ansehen

  * Im Projekt, linke Seitenleiste: **AI > Sessions**
  * In VS Code und JetBrains: Tab **Flows**, Abschnitt **Recent agent sessions**

### AI Catalog

  1. Oben **Search or go to > Explore**
  1. **AI Catalog**, Tab **Agents**
  1. **Actions > Duplicate** kopiert einen Agenten (nur GitLab.com, Maintainer oder Owner)

Hier entstehen auch eigene Agenten und Flows. Der **Flow Creator** (Agent) hilft dabei aus dem Chat heraus.

## Einen Agenten im Chat aufrufen

Laut Doku waehlst du den Agenten **beim Anlegen einer neuen Unterhaltung** aus einer Liste. Es gibt keine @-Erwaehnung und keinen Slash-Befehl dafuer.

### In der GitLab-Oberflaeche

  1. Projekt oeffnen
  1. In der **GitLab Duo-Seitenleiste** (rechte Bildschirmseite) auf **New GitLab Duo Chat** klicken (Stift-Symbol)
  1. Aus der **Dropdown-Liste** einen Agenten waehlen, z.B. **CI Expert**. Ohne Auswahl antwortet der Standard-Agent
  1. Unter dem Eingabefeld muss der Schalter **Agentic** an sein
  1. Frage eingeben und mit Enter oder **Send** abschicken

### In VS Code

  1. Seitenleiste **GitLab Duo** oeffnen
  1. Unter dem Eingabefeld die Agent-Dropdown-Liste oeffnen und z.B. **Planner** waehlen

### In JetBrains

  1. Rechte Werkzeugleiste **GitLab Duo Agent Platform** oeffnen
  1. Unter dem Eingabefeld die Agent-Dropdown-Liste waehlen

### Gut zu wissen

  * Eine Unterhaltung **behaelt ihren Agenten**. Fuer einen anderen Agenten startest du eine neue Unterhaltung (in der IDE fragt der Chat nach und startet sie)
  * `/new` startet eine neue Unterhaltung mit **demselben** Agenten
  * `/flow:<name>` und `/goal` starten **Flows**, keine Agenten
  * Der Standard-Agent hat in der Doku keinen eigenen Namen ("default GitLab Duo agent")
  * Taucht die Liste nicht auf: Agenten in der Gruppe eingeschaltet? Tarif mit Duo?

## Wie startet ein Flow?

![Flow starten](bilder/duo-flows-starten.svg)

  * **Developer Flow** in der Oberflaeche: Issue dem Flow zuweisen, `@duo-developer-<namespace>` erwaehnen, Button **Implement** oder den Status eines Work Items aendern. Es entsteht oder aktualisiert sich ein MR zur Pruefung
  * **Agentic Chat**: der Chat kann Developer, Code Review und Fix CI/CD Pipeline als eigene Sitzung starten
  * **Duo CLI**: der Developer Flow laeuft dort, wo die CLI laeuft (meist dein Rechner)
  * **IDE**: Tab **Flows**, der Flow "Software Development" erstellt einen Plan und arbeitet ihn ab
  * **Automatisch**: SAST- und Secret-False-Positive-Flows laufen nach Security-Scans. "Breaking Change Resolution" laeuft, wenn die Pipeline eines Dependency-Update-MRs fehlschlaegt
  * **Fix CI/CD Pipeline**: Button am fehlgeschlagenen Job, siehe [Duo einrichten](10-gitlab-duo-einrichten.md)

Voraussetzungen im Projekt laut Doku: Flow execution an, ein Service-Account, den die Push Rules erlauben, und ein Runner (Instance Runner oder eigener).

## Einordnung

  * **Agent** = du sprichst mit einem Spezialisten, du steuerst jeden Schritt
  * **Flow** = ein Ablauf laeuft selbststaendig und liefert ein Ergebnis zum Pruefen (meist einen MR)
  * Ein Ergebnis von Duo ist ein **Vorschlag**. Lies ihn, bevor du mergst
  * Jeder Aufruf kann GitLab Credits verbrauchen (Settings > GitLab Duo > View usage dashboard)
  * Die sechs Agenten aus manchen Praesentationsfolien (Developer, Code Review, Test, Security, Process, Release) sind **keine** GitLab-Liste: Developer und Code Review sind **Flows**, Security heisst **Security Analyst** (Agent) bzw. **Security Review** (Flow). Test, Process und Release finden sich in der Doku nicht

## Offen

  * Nicht getestet: alle Klickwege und Namen (nur nach Doku)
  * Version des Kurskontos pruefen: Das "Neue Agenten sind aus"-Verhalten haengt von 19.6/19.7 ab
  * Die Seite zum CI Expert (`docs.gitlab.com/topics/build_your_application/ci_expert_agent/`) wurde nicht gelesen
  * Tarif je Agent steht auf den einzelnen Agent-Seiten, nicht in dieser Uebersicht
