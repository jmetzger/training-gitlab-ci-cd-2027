# Uebung: Zertifikat pruefen, bevor deployt wird

![Zertifikat pruefen, bevor deployt wird](bilder/zertifikat-pruefen.svg)

## Hintergrund

Ein abgelaufenes Zertifikat faellt oft erst beim Test nach dem Deploy auf.
Besser: ein Job vorweg prueft das Zertifikat und stoppt die Pipeline,
wenn es bald ablaeuft. Zusaetzlich legt die Pipeline automatisch ein Ticket an.

Das Zertifikat muss dazu nicht im Projekt liegen. `openssl s_client` verbindet sich
mit der Zieladresse und liest das Zertifikat, das der Server dort ausliefert.

## Was wir bauen

  1. Stage `pretest`: Job `cert-check` liest das Zertifikat der Zieladresse
     * `-checkend 1209600` schlaegt fehl, wenn es in weniger als 14 Tagen ablaeuft (1209600 Sekunden)
  1. Stage `deploy`: laeuft nur, wenn `cert-check` gruen war
  1. Stage `ticket`: Job `cert-ticket` laeuft nur bei einem Fehler (`when: on_failure`) und legt ein Issue an

## Schritt 1: Projekt anlegen

  1. Neues leeres Projekt auf gitlab.com anlegen, z.B. `t-zertifikat`
  1. Datei `.gitlab-ci.yml` im Projekt anlegen (siehe Schritt 3)

## Schritt 2: Token fuer das Ticket

Der Ticket-Job spricht die GitLab-API an und braucht dafuer ein Token.

  1. Settings > Access tokens > Add new token
     * Name: `ticket`, Rolle: Developer, Scope: `api`
     * Token kopieren (wird nur einmal angezeigt)
  1. Settings > CI/CD > Variables > Add variable
     * Key: `TICKET_TOKEN`
     * Value: das kopierte Token
     * Haken bei "Mask variable" setzen
     * Haken bei "Protect variable" abwaehlen (sonst steht sie auf Branches wie `feature/*` nicht zur Verfuegung)

Ohne diese Variable scheitert der Ticket-Job mit `401 Unauthorized`.

## Schritt 3: Pipeline

```
stages:
  - pretest
  - deploy
  - ticket

variables:
  APP_HOST: expired.badssl.com

cert-check:
  stage: pretest
  image: alpine:3.20
  script:
    - apk add --no-cache openssl
    - echo | openssl s_client -connect $APP_HOST:443 -servername $APP_HOST 2>/dev/null | openssl x509 -noout -enddate
    - echo | openssl s_client -connect $APP_HOST:443 -servername $APP_HOST 2>/dev/null | openssl x509 -noout -checkend 1209600

deploy:
  stage: deploy
  script:
    - echo "Deploy laeuft nur, wenn das Zertifikat ok ist"

cert-ticket:
  stage: ticket
  image: alpine:3.20
  rules:
    - when: on_failure
  script:
    - apk add --no-cache curl
    - 'curl --fail-with-body --request POST --header "PRIVATE-TOKEN: $TICKET_TOKEN" --data-urlencode "title=Zertifikat $APP_HOST laeuft ab" --data-urlencode "description=Gefunden von Pipeline $CI_PIPELINE_URL" "$CI_API_V4_URL/projects/$CI_PROJECT_ID/issues"'
```

  * `expired.badssl.com` ist ein oeffentlicher Testserver mit einem abgelaufenen Zertifikat
  * `-servername` setzt SNI. Ohne SNI liefert ein Server mit mehreren Hostnamen (z.B. ein Loadbalancer) evtl. das falsche Zertifikat
  * `echo |` schliesst die Verbindung sofort, sonst wartet `s_client` auf Eingabe

## Schritt 4: Fehlerfall pruefen

Pipeline laufen lassen (Build > Pipelines). Erwartet:

  * `cert-check`: failed, im Log steht `notAfter=Apr 12 23:59:59 2015 GMT` und `Certificate will expire`
  * `deploy`: skipped
  * `cert-ticket`: success
  * Unter Plan > Issues liegt ein neues Issue "Zertifikat expired.badssl.com laeuft ab" mit Link zur Pipeline

## Schritt 5: Gegenprobe mit gueltigem Zertifikat

  1. Build > Pipelines > Run pipeline
  1. Variable `APP_HOST` mit Wert `gitlab.com` eintragen, Pipeline starten

Erwartet:

  * `cert-check`: success, im Log `Certificate will not expire`
  * `deploy`: success
  * `cert-ticket`: skipped

## Hinweise fuer den Alltag

  * Der Shared Runner auf gitlab.com erreicht nur oeffentliche Ziele. Fuer interne Adressen (hinter Firewall, VPN) braucht es einen eigenen Runner im Netz (siehe Block 4)
  * Mehrere Hostnamen hinter einer Adresse (z.B. F5-Loadbalancer): jeden Hostnamen einzeln pruefen
  * Liegt das Zertifikat nicht beim Ziel, sondern bei dir (Client-Zertifikat, Truststore, Secret), kann man es von aussen nicht lesen. Dann die Datei als File-Variable ablegen und mit `openssl x509 -in $CERT_FILE -noout -checkend 1209600` pruefen
  * Regelmaessig pruefen, nicht nur beim Deploy: Build > Pipeline schedules, z.B. einmal pro Woche
  * Statt eines GitLab-Issues kann der Ticket-Job auch ein Jira-Ticket per REST-API anlegen
  * Das Ablaufdatum von `TICKET_TOKEN` im Blick behalten: ein abgelaufenes Token scheitert wieder mit `401`
