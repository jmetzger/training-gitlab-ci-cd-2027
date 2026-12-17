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

Wer die Historie braucht: jira2gitlab bzw. Jira2Lab, ein eigenes Skript ueber die API oder die GitLab Professional Services.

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
