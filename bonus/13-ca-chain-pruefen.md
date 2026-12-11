# Uebung: CA-Zertifikate und Chain pruefen (auch aus OpenShift)

![CA-Zertifikate und Chain pruefen](bilder/ca-chain-pruefen.svg)

## Hintergrund

Die Seite "Zertifikat pruefen" liest das Zertifikat eines Servers. Hier geht es um die
**CA-Datei** (Root und Intermediates), der ein Pod oder ein Job vertraut. Ein
abgelaufenes oder fehlendes Glied in dieser Kette bricht TLS-Verbindungen, obwohl das
Serverzertifikat selbst gueltig ist.

Das Serverzertifikat wird dafuer nicht gebraucht. Alles steht in der CA-Datei.

Geprueft wird fuer jedes Zertifikat der Datei:

  * Gueltigkeitszeitraum (nicht abgelaufen, nicht erst in der Zukunft gueltig)
  * Warnung, wenn es in weniger als 30 Tagen ablaeuft
  * Verkettung: Das Zertifikat ist bis zu einem Anker in derselben Datei signiert (`openssl verify`)

Nicht geprueft wird der Widerruf (CRL/OCSP).

## Was wir bauen

  1. Stage `holen`: Job `ca-holen` liest die CA-Datei und gibt sie als Artefakt weiter
     * Variante A: aus einer File-Variable
     * Variante B: aus einer ConfigMap in OpenShift, per `curl` und `jq`
  1. Stage `pruefen`: Job `ca-chain-pruefen` zerlegt die Datei und prueft jedes Zertifikat
  1. Der Job wird rot, wenn ein Zertifikat abgelaufen ist, bald ablaeuft oder die Chain nicht verkettet ist

## Schritt 1: Projekt anlegen

  1. Neues leeres Projekt auf gitlab.com anlegen, z.B. `t-ca-chain`
  1. Datei `.gitlab-ci.yml` im Projekt anlegen (siehe Schritt 3 oder 4)

## Schritt 2: CA-Datei bereitstellen (Variante A)

Die CA-Datei kommt als CI/CD-Variable vom Typ **File**:

  1. Settings > CI/CD > Variables > Add variable
     * Type: **File**
     * Key: `CA_BUNDLE`
     * Value: die PEM-Datei, mehrere Zertifikate untereinander
     * Haken bei "Protect variable" abwaehlen (sonst fehlt sie auf Branches wie `feature/*`)

Eine Testdatei mit zwei Zertifikaten (Root und Intermediate von Let's Encrypt) holst du so:

```
curl -s https://letsencrypt.org/certs/isrgrootx1.pem > ca-bundle.crt
curl -s https://letsencrypt.org/certs/2024/r11.pem >> ca-bundle.crt
grep -c "BEGIN CERTIFICATE" ca-bundle.crt
```

Der Inhalt von `ca-bundle.crt` kommt in das Feld Value. Das Intermediate R11 laeuft am 12.03.2027 ab: ab dem 10.02.2027 meldet der Job dafuer die 30-Tage-Warnung (rot). Das ist gewollt und zeigt die Warnung.

## Schritt 3: Pipeline (Variante A, File-Variable)

```
stages:
  - pruefen

ca-chain-pruefen:
  stage: pruefen
  image: alpine:3.20
  variables:
    WARN_TAGE: "30"
  script:
    - apk add --no-cache openssl
    - test -s "$CA_BUNDLE" || { echo "CA-Datei leer"; exit 1; }
    - grep -q "BEGIN CERTIFICATE" "$CA_BUNDLE" || { echo "Kein Zertifikat in der Datei"; exit 1; }
    - mkdir -p /tmp/ca && cd /tmp/ca
    - awk '/BEGIN CERT/{n++} n{print > ("c-" n ".pem")}' "$CA_BUNDLE"
    - echo "Anzahl Zertifikate:" $(ls c-*.pem | wc -l)
    - |
      FEHLER=0
      WARN_SEK=$((WARN_TAGE * 86400))
      for f in c-*.pem; do
        echo "=== $f"
        openssl x509 -in "$f" -noout -subject -issuer -startdate -enddate
        if ! openssl x509 -in "$f" -noout -checkend 0; then
          echo "FEHLER: abgelaufen"; FEHLER=1
        elif ! openssl x509 -in "$f" -noout -checkend "$WARN_SEK"; then
          echo "WARNUNG: laeuft in weniger als $WARN_TAGE Tagen ab"; FEHLER=1
        fi
        if ! openssl verify -CAfile "$CA_BUNDLE" "$f"; then
          echo "FEHLER: Chain nicht verifizierbar"; FEHLER=1
        fi
      done
      exit $FEHLER
```

  * `awk` schreibt jedes Zertifikat in eine eigene Datei `c-1.pem`, `c-2.pem`, ...
  * `-checkend 0` schlaegt fehl, wenn das Zertifikat schon abgelaufen ist
  * `-checkend 2592000` schlaegt fehl, wenn es in weniger als 30 Tagen ablaeuft (30 * 86400 Sekunden)
  * `openssl verify -CAfile` prueft die Signatur gegen alle Zertifikate der Datei
  * Das Skript laeuft bis zum Ende und meldet alle Fehler, nicht nur den ersten

## Schritt 4: CA-Datei aus OpenShift holen (Variante B)

Statt der File-Variable liest ein eigener Job die CA-Datei aus der ConfigMap
`user-ca-bundle` im Namespace `openshift-config`. Er braucht dafuer ein Token mit Leserecht.

Variablen im Projekt:

  * `OC_SERVER`: API-Adresse, z.B. `https://api.cluster.example.com:6443`
  * `OC_TOKEN`: Token mit Leserecht auf die ConfigMap (Haken bei "Mask variable")
  * `OC_CA`: Type **File**, die CA des Clusters fuer die API (damit `curl` ohne `-k` auskommt)

```
stages:
  - holen
  - pruefen

ca-holen:
  stage: holen
  image: alpine:3.20
  script:
    - apk add --no-cache curl jq
    - |
      curl -sf --cacert "$OC_CA" -H "Authorization: Bearer $OC_TOKEN" \
        "$OC_SERVER/api/v1/namespaces/openshift-config/configmaps/user-ca-bundle" \
        | jq -r '.data["ca-bundle.crt"]' > ca-bundle.crt
    - test -s ca-bundle.crt || { echo "CA-Datei leer"; exit 1; }
    - grep -q "BEGIN CERTIFICATE" ca-bundle.crt || { echo "Kein Zertifikat in der Datei"; exit 1; }
    - echo "Anzahl Zertifikate:" $(grep -c "BEGIN CERTIFICATE" ca-bundle.crt)
  artifacts:
    paths:
      - ca-bundle.crt
    expire_in: 1 hour

ca-chain-pruefen:
  stage: pruefen
  image: alpine:3.20
  needs: [ca-holen]
  variables:
    WARN_TAGE: "30"
  script:
    - apk add --no-cache openssl
    - mkdir -p /tmp/ca
    - awk '/BEGIN CERT/{n++} n{print > ("/tmp/ca/c-" n ".pem")}' ca-bundle.crt
    - |
      FEHLER=0
      WARN_SEK=$((WARN_TAGE * 86400))
      for f in /tmp/ca/c-*.pem; do
        echo "=== $f"
        openssl x509 -in "$f" -noout -subject -enddate
        if ! openssl x509 -in "$f" -noout -checkend 0; then
          echo "FEHLER: abgelaufen"; FEHLER=1
        elif ! openssl x509 -in "$f" -noout -checkend "$WARN_SEK"; then
          echo "WARNUNG: laeuft in weniger als $WARN_TAGE Tagen ab"; FEHLER=1
        fi
        if ! openssl verify -CAfile ca-bundle.crt "$f"; then
          echo "FEHLER: Chain nicht verifizierbar"; FEHLER=1
        fi
      done
      exit $FEHLER
```

  * `jq -r '.data["ca-bundle.crt"]'` liest den Wert korrekt, auch mit Zeilenumbruechen und Escapes. Eine Auswertung mit `sed` ist dagegen fragil
  * `curl -f` bricht bei HTTP-Fehlern (401, 403, 404) ab. Der Runner fuehrt die Pipe mit `pipefail` aus, der Job scheitert dann mit `exit code 22` (getestet mit falschem Token)
  * `--cacert "$OC_CA"` prueft das API-Zertifikat. Ein `-k` waere genau die Pruefung, die wir hier machen wollen, abgeschaltet
  * Die zwei `test`/`grep`-Zeilen fangen den Rest ab: Antwort ohne Zertifikat, z.B. wenn die ConfigMap den Key nicht hat (`jq` liefert dann `null`)
  * Das Token braucht nur `get` auf die ConfigMap `user-ca-bundle` in `openshift-config`
  * Statt `user-ca-bundle` kann die ConfigMap auch `kube-root-ca.crt` (Key `ca.crt`) oder `default-ingress-cert` in `openshift-config-managed` (Key `ca-bundle.crt`) sein

## Schritt 5: Ergebnis lesen

Pipeline laufen lassen (Build > Pipelines). Erwartet im Log, je Zertifikat:

  * `notAfter=...` und das Subject
  * `Certificate will not expire` bzw. bei Ablauf `Certificate will expire`
  * `c-1.pem: OK`, wenn das Zertifikat bis zu einem Anker in der Datei verkettet ist

Bedeutung der Fehler:

  * `unable to get local issuer certificate`: ein Zwischenzertifikat oder die Root fehlt in der Datei
  * `certificate has expired`: das Zertifikat ist abgelaufen
  * Job rot: mindestens ein Zertifikat ist abgelaufen, laeuft bald ab oder die Chain ist unvollstaendig

## Schritt 6: Fehlerfall pruefen

Ein Intermediate ohne Root: In der Variable `CA_BUNDLE` nur das zweite Zertifikat (`r11.pem`) eintragen.

Erwartet:

  * Der Job wird rot
  * `openssl verify` meldet fuer das Intermediate `unable to get local issuer certificate`, weil die Root fehlt

Danach beide Zertifikate wieder eintragen, der Job wird gruen.

Ein abgelaufenes Zertifikat:

```
echo | openssl s_client -connect expired.badssl.com:443 -servername expired.badssl.com 2>/dev/null | openssl x509 > expired.pem
```

Den Inhalt von `expired.pem` an `CA_BUNDLE` anhaengen. Der Job wird rot mit `FEHLER: abgelaufen`.

## Schritt 7: Regelmaessig pruefen

  1. Build > Pipeline schedules > New schedule
  1. Intervall z.B. `0 6 * * 1` (montags 06:00)
  1. Bei rotem Job schickt GitLab die Standard-Pipeline-Mail

## Hinweise fuer den Alltag

  * Bei grossen System-Bundles (z.B. dem injizierten `trusted-ca-bundle` mit ueber 100 Zertifikaten) die Ausgabe auf die eigene CA einschraenken: Schleife nur ausfuehren, wenn `openssl x509 -noout -subject` zum Namen der eigenen CA passt
  * Fehlt die Root in der Datei absichtlich, prueft `openssl verify -partial_chain -CAfile ca-bundle.crt c-1.pem` das oberste Glied als Anker
  * Das Bundle im Pod selbst pruefen (ohne Pipeline): `kubectl exec <pod> -- cat /etc/ssl/certs/ca-certificates.crt > ca-bundle.crt`, danach dieselbe Schleife. Auf RHEL-Images liegt es unter `/etc/pki/ca-trust/extracted/pem/tls-ca-bundle.pem`
  * Java nutzt einen eigenen Truststore: `keytool -list -cacerts` zeigt die Zertifikate
  * Auf OpenShift laufen Pods standardmaessig ohne Root. Die Jobs hier laufen auf dem Runner in einem eigenen Image und sind davon nicht betroffen. Laeuft der Runner selbst auf OpenShift, scheitert `apk add` evtl. Dann ein Image mit vorinstalliertem `openssl`, `curl` und `jq` nehmen
  * Das Token `OC_TOKEN` und seine Rechte regelmaessig pruefen: ein abgelaufenes oder entzogenes Token scheitert mit `401` bzw. `403`
