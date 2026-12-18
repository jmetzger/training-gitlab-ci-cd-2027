# Uebung: Komplette Java-Pipeline mit Deployment auf den Jumphost

![Java-Pipeline vom Commit bis zum Container](bilder/java-pipeline.svg)

## Ziel

Eine kleine Spring-Boot-Anwendung (Maven, Java 21) durchlaeuft die ganze Kette:

| Stage | Job | Was passiert |
|-------|-----|--------------|
| test | `unit-test` | JUnit-Tests, Ergebnis im Merge Request |
| build | `build-jar` | `target/app.jar` als Artefakt |
| image | `build-image` | Docker-Image bauen, in die Registry schieben |
| scan | `secret-scan`, `image-scan` | Trivy sucht Passwoerter im Code und Luecken im Image |
| deploy-test | `deploy-test` | Container per SSH auf dem Jumphost starten |
| integration-test | `integration-test` | Anfragen gegen die laufende Anwendung |
| deploy-prod | `deploy-prod` | Gleiches Image als Produktion, per Klick |

Die Anwendung hat drei Adressen: `/` (Version und Umgebung), `/price?net=100` (Bruttopreis) und `/actuator/health`.

## Voraussetzung

- Dein gitlab.com-Account
- Vom Trainer: Adresse des Jumphosts, dein Benutzer `tlnN` und das Passwort

## Schritt 1: Deine Zugangsdaten vom Jumphost holen

Melde dich am Jumphost an (PuTTY oder `ssh tlnN@<jumphost>`).

```
cat ~/deploy-info.txt
cat ~/.ssh/deploy
```

Der erste Befehl zeigt deine Werte und URLs. Der zweite zeigt den privaten Schluessel, mit dem sich die Pipeline
als **dein** Benutzer anmeldet. Kopiere alles von `-----BEGIN` bis `-----END ... KEY-----`.

## Schritt 2: Projekt und Variablen anlegen

Lege auf gitlab.com ein neues, leeres Projekt an: **New project > Create blank project**, Name `java-pipeline`,
Haken bei **Initialize repository with a README**.

Dann **Settings > CI/CD > Variables > Add variable**:

| Key | Value | Type |
|-----|-------|------|
| `SSH_PRIVATE_KEY` | der kopierte Schluessel, mit einer Leerzeile am Ende | File |
| `VM_HOST` | Adresse des Jumphosts | Variable |
| `VM_USER` | dein Benutzer, z.B. `tln3` | Variable |

Den Haken **Protect variable** kannst du gesetzt lassen, weil `main` geschuetzt ist.
Fuer Schritt 7 (Merge Request) braucht der Feature-Branch keine Variablen.

## Schritt 3: Anwendung anlegen

Oeffne **Code > Web IDE** und lege diese Dateien an. Die Pfade muessen genau stimmen
(beim Anlegen kannst du den ganzen Pfad inklusive Ordnern eingeben).
Den Inhalt kopierst du aus den Links (Button **Copy raw file** auf GitHub):

- [pom.xml](java-app/pom.xml)
- [Dockerfile](java-app/Dockerfile)
- [docker-compose.yml](java-app/docker-compose.yml)
- [src/main/java/de/schulung/shop/ShopApplication.java](java-app/src/main/java/de/schulung/shop/ShopApplication.java)
- [src/main/java/de/schulung/shop/ShopController.java](java-app/src/main/java/de/schulung/shop/ShopController.java)
- [src/main/java/de/schulung/shop/PriceCalculator.java](java-app/src/main/java/de/schulung/shop/PriceCalculator.java)
- [src/test/java/de/schulung/shop/PriceCalculatorTest.java](java-app/src/test/java/de/schulung/shop/PriceCalculatorTest.java)
- [src/test/java/de/schulung/shop/ShopControllerTest.java](java-app/src/test/java/de/schulung/shop/ShopControllerTest.java)
- [.gitlab-ci.yml](java-app/.gitlab-ci.yml)

Committe alles **in einem Commit** auf `main`.

## Schritt 4: Pipeline beobachten

Unter **Build > Pipelines** laufen die Jobs nacheinander, `deploy-prod` wartet auf deinen Klick.

- Im Tab **Tests** der Pipeline siehst du die 5 Unit-Tests.
- Im Log von `image-scan` steht die Liste der gefundenen Luecken.
- Unter **Operate > Environments** steht `test` mit der URL.

Oeffne im Browser `http://<jumphost>:<8100 + N>/price?net=100`.

## Schritt 5: In die Produktion ausrollen

Klicke in der Pipeline auf den Play-Button von `deploy-prod`.
Danach laeuft auf Port `8200 + N` dasselbe Image wie im Test. Es wird **nicht neu gebaut**.

Auf dem Jumphost:

```
docker ps --filter name=shop-
```

## Schritt 6: Neue Version ausrollen

Aendere in `ShopController.java` den Namen `"shop"` in `"shop-neu"` und committe auf `main`.
Der Test zeigt nach der Pipeline die neue Version, die Produktion noch die alte, bis du `deploy-prod` startest.

## Schritt 7: Fehlerfall Unit-Test

Lege einen Branch an, aendere in `PriceCalculator.java` die Mehrwertsteuer auf `1.16` und erstelle einen Merge Request.
`unit-test` wird rot, das Widget im MR nennt die fehlgeschlagenen Tests. Alle folgenden Jobs werden uebersprungen,
es wird nichts gebaut und nichts ausgerollt.

## Schritt 8: Fehlerfall verwundbare Bibliothek

Trage auf einem weiteren Branch in der `pom.xml` unter `<dependencies>` eine alte Bibliothek ein:

```
<dependency>
  <groupId>org.apache.logging.log4j</groupId>
  <artifactId>log4j-core</artifactId>
  <version>2.14.1</version>
</dependency>
```

Tests und Build bleiben gruen, `image-scan` wird rot und nennt unter anderem `CVE-2021-44228` (Log4Shell).

## Rollback

Unter **Operate > Environments > production** siehst du alle Deployments.
Ueber den Button zum erneuten Ausrollen bei einem aelteren Eintrag laeuft die alte Version wieder.

## Was lernen wir daraus?

- Einmal bauen, mehrfach ausrollen: Test und Produktion bekommen dasselbe Image (Tag = Commit).
- Der Scan laeuft **vor** dem Deployment. Ist er rot, kommt nichts auf den Server.
- `docker compose up --wait` macht den Deploy-Job rot, wenn die Anwendung nicht gesund wird.
- Der Registry-Login auf dem Jumphost nutzt das Job-Token und wird nach dem Ausrollen wieder beendet.
- Jeder meldet sich mit eigenem Benutzer an. Die Container teilen sich aber **einen** Docker-Daemon:
  Wer in der Gruppe `docker` ist, sieht und steuert alle Container und hat praktisch root-Rechte.
  Fuer echte Systeme: eigener Host pro Team oder rootless Docker.

## Aufraeumen

Auf dem Jumphost:

```
docker compose -p shop-test-$USER down
docker compose -p shop-prod-$USER down
```
