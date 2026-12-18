# Issues in GitLab und Umstieg von Jira

![Umstieg von Jira nach GitLab](bilder/issues-jira-umstieg.svg)

## Wie heissen die Tickets in GitLab?

  * Ein Ticket heisst **Issue**
  * **Work items** ist der Oberbegriff (Issues, Tasks, Epics, Incidents)
  * Im Projekt unter **Plan**:
    * **Work items**: Liste der Tickets, hier legst du neue an
    * **Issue boards**: dieselben Issues als Kanban-Board

## Kann man problemlos von Jira wechseln?

Nein, nicht mit dem eingebauten Importer.

  * Er uebernimmt im Wesentlichen Titel, Beschreibung und Labels, Benutzer lassen sich zuordnen
  * Kommentare und Zustaendige (Assignees) kommen nicht mit
  * Anhaenge, Verknuepfungen, Sprints, Status und Epics nennt die Doku nicht als Importinhalt
  * Uebrige Felder landen als Text in der Beschreibung
  * Die Jira-Formatierung wird nicht nach Markdown umgewandelt und kann kaputtgehen

Wer die Historie braucht, hat diese Moeglichkeiten:

  * **jira2gitlab:** Skript eines Drittanbieters (https://github.com/swingbit/jira2gitlab), nicht von GitLab und nicht von GitLab unterstuetzt
  * **Jira2Lab:** Fork davon, gepflegt von den GitLab Professional Services (ob oeffentlich verfuegbar, ist nicht geprueft)
  * ein eigenes Skript ueber die API
  * die GitLab Professional Services (kostenpflichtig)

Die Skripte sind nicht ausprobiert. Vor dem Einsatz an einem Testprojekt pruefen, welche Felder sie uebernehmen (Kommentare, Anhaenge, Zustaendige), und den Code ansehen: sie laufen mit Zugangsdaten zu Jira und GitLab.

## Was hat Jira, das GitLab nicht oder nur eingeschraenkt hat?

| Jira | GitLab |
|---|---|
| Frei konfigurierbare Workflows (Uebergaenge, Bedingungen, Validatoren) | Eigene Status ab Premium, keine vergleichbare Uebergangslogik. Free: nur offen/geschlossen |
| Beliebige eigene Felder, Masken pro Vorgangstyp | Custom Fields ab Premium, max. 50 pro Top-Level-Gruppe und 10 pro Typ |
| Eigene Vorgangstypen | Noch in Arbeit (Beta) |
| Epics | Ab Premium, verschachtelt nur in Ultimate |
| Sprints, Story Points | Iterations und Weight, ab Premium |
| JQL | Filter und GLQL, deutlich weniger maechtig |
| Dashboards mit Gadgets, viele Berichte | Weniger, kaum so frei zusammenstellbar |
| Feingranulare Berechtigungsschemata | Vor allem feste Rollen (eigene Rollen nur in Ultimate) |
| Grosser Marketplace (z.B. Tempo, Xray) | Viel kleineres Angebot, Zeiterfassung ist eingebaut |
| Jira Service Management | Nur ein einfacher Service Desk |

Die Jira-Vergleiche sind eine Einschaetzung und nicht in jedem Punkt geprueft. Tarife koennen sich aendern.

## Was fehlt Entwicklern und im Release Management?

Fuer Entwickler fehlt wenig Kritisches, beim Release Management sind die Luecken deutlicher.

### Release Management

| Problem | Auswirkung | Behelf in GitLab |
|---|---|---|
| Kein "Fix Version" / "Affects Version" mit Mehrfachauswahl, ein Issue hat nur **einen** Milestone | Ein Bugfix, der in 2.4, 2.5 und 3.0 landet, ist schlecht abbildbar | Labels wie fix-2.4 (keine Scoped Labels mit ::, diese schliessen sich gegenseitig aus) oder je Version ein eigenes Issue |
| Keine Release-Uebersicht wie in Jira (Fortschritt, Warnungen bei offenen MRs oder roten Builds) | Status muss zusammengesucht werden | Milestone-Seite, eigene Auswertung ueber die API |
| Keine Freigabeschritte im Ticket-Workflow | "Von QA abgenommen" laesst sich nicht erzwingen | MR-Approvals und Deployment-Approvals (ab Premium) |
| Release Notes entstehen nicht automatisch aus den Tickets | Handarbeit | Changelog-API aus Commit-Trailern |
| Abhaengigkeiten ueber Teams und Projekte nur eingeschraenkt | Release-Planung wird unuebersichtlich | "Blocks"-Verknuepfungen und Roadmap (kostenpflichtige Tarife) |

### Entwickler

  * Status aendert sich nicht so frei automatisch (z.B. "MR offen -> In Review"). Ohne Zusatzskript wird das Issue beim Merge im Wesentlichen nur geschlossen (Closes #12)
  * Suche schwaecher als JQL, besonders bei Abfragen ueber die Historie
  * Unteraufgaben und Hierarchien weniger flexibel
  * Vorteil: Issue, Branch, Merge Request, Pipeline und Deployment sind ohne Zusatzaufwand verbunden

### Vor einem Umstieg pruefen

  1. Werden mehrere Versionen parallel gepflegt?
  2. Braucht es nachweisbare Freigaben, z.B. fuer Audits?
  3. Gibt es Releases, die viele Projekte gleichzeitig betreffen?

Bei Ja zu 1 oder 2: vorher an einem echten Release durchspielen.

## Empfehlung: Release-Planung mit GitLab Issues?

**Voraussetzung: Subscription Premium oder Ultimate.** Im Free-Tarif wuerde ich GitLab Issues dafuer nur bei einer Version und einem Team empfehlen, sonst Jira behalten.

![Release-Planung mit GitLab Issues: Free oder Premium](bilder/release-planung-entscheidung.svg)

Mit Premium oder Ultimate gilt:

  * **Mehrere Versionen parallel:** Ein Issue hat weiter nur einen Milestone. Ein Custom Field (Mehrfachauswahl, Premium) kann "Fix Versions" nachbilden. Vorher testen, ob Filter und Berichte reichen
  * **Nachweisbare Freigaben:** MR-Approvals, Deployment-Approvals und geschuetzte Umgebungen (Premium), Audit Events (Ultimate)
  * **Releases ueber viele Projekte:** Epics, Roadmap, Blocks-Verknuepfungen und Gruppen-Milestones (Premium), verschachtelte Epics nur in Ultimate
  * **Release Notes:** Die Changelog-API arbeitet mit Commit-Trailern, nicht mit den Tickets. Vorher klaeren, wie die Notes entstehen sollen

**Empfehlung:** Mit Premium ja. Ultimate ist dafuer nur fuer verschachtelte Epics und die Audit-Funktionen noetig.

Die Einschaetzung beruht auf Kenntnisstand und ist nicht an einem echten Release geprueft.

## Einschaetzung

  * Entwicklerteams mit schlanken Ablaeufen: GitLab reicht meist gut (enge Verbindung zu Merge Requests und Pipelines)
  * Fachabteilungen mit komplexen Workflows, vielen Pflichtfeldern oder Service Management: eher Jira behalten und die Jira-Integration nutzen
  * Vor einem Umzug ein echtes Projekt probeweise importieren und pruefen, was fehlt

## Links

  * https://docs.gitlab.com/user/project/import/jira/
  * https://docs.gitlab.com/user/work_items/status/
  * https://docs.gitlab.com/user/work_items/custom_fields/
  * https://docs.gitlab.com/user/group/epics/
  * https://docs.gitlab.com/integration/jira/
  * https://docs.gitlab.com/user/project/changelogs/
