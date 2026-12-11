# Uebung: Eigene CA fuer Node.js in Kubernetes/OpenShift (Pod zu Pod), Zertifikat vor dem Rollout pruefen

![CA-Zertifikat fuer Node.js, Pod zu Pod](bilder/ca-zertifikat-nodejs.svg)

## Hintergrund

Zwei Pods sprechen per HTTPS miteinander. Das Server-Zertifikat stammt von einer eigenen CA
(z.B. von einem Dienstleister des Kunden). Damit der Client-Pod dem Server vertraut,
muss er die CA kennen.

Es sind zwei verschiedene Zertifikate im Spiel:

| Datei | Wer braucht sie | Wo landet sie im Cluster |
|-------|-----------------|--------------------------|
| `tls.crt` + `tls.key` (Server-Zertifikat und Schluessel) | Backend-Pod | Secret `backend-tls` |
| `ca.crt` (CA-Zertifikat, oeffentlich) | Client-Pod | ConfigMap `firmen-ca` |

### Wird die CA automatisch in den Pod geschrieben?

Nein, nicht die eigene CA. Automatisch liegt in jedem Pod nur die CA der Kubernetes-API
(`/var/run/secrets/kubernetes.io/serviceaccount/ca.crt`). OpenShift legt zusaetzlich die
`service-ca.crt` fuer Zertifikate ab, die der Cluster selbst ausstellt (Annotation
`service.beta.openshift.io/serving-cert-secret-name`). Eine CA vom Dienstleister gehoert nicht dazu.

Sie muss also vorher in den Cluster gebracht werden, und im CI-Job ist sie ebenfalls nicht vorhanden.
Dort kommt sie aus einer File-Variable oder aus dem Repo.

### Das Reihenfolge-Problem

  1. Ein Pod, der eine ConfigMap oder ein Secret einbindet, startet nicht, solange es fehlt:
     Status `ContainerCreating`, Event `FailedMount ... configmap "..." not found`
  1. Ist das Zertifikat kaputt (abgelaufen, falscher Hostname, falsche CA), merkt man es sonst erst im laufenden Betrieb
  1. Deshalb die Reihenfolge in der Pipeline: erst pruefen, dann CA und Secret anlegen, dann den Pod ausrollen

## Was wir bauen

  1. Teil A: Node.js-Backend und -Client im Cluster, Client scheitert ohne CA und laeuft mit CA
  1. Teil B: Pipeline mit drei Stages `pretest` (Zertifikat pruefen), `config` (CA und Secret anlegen), `deploy` (Pod ausrollen)

## Teil A: Pod zu Pod im Cluster

### Schritt 1: Eigene CA und Server-Zertifikat erzeugen

In der Praxis liefert der Dienstleister diese Dateien. Hier simulieren wir das (Bastion, im eigenen Namespace):

```
cd
mkdir -p ca-test
cd ca-test
openssl req -x509 -newkey rsa:2048 -nodes -days 365 -subj "/CN=Firmen-Test-CA" -keyout ca.key -out ca.crt
openssl req -newkey rsa:2048 -nodes -subj "/CN=backend.$USER.svc" -keyout tls.key -out tls.csr
printf "subjectAltName=DNS:backend.$USER.svc" > ext.cnf
openssl x509 -req -in tls.csr -CA ca.crt -CAkey ca.key -CAcreateserial -days 30 -extfile ext.cnf -out tls.crt
```

  * `ca.crt` ist die CA, `tls.crt` das Server-Zertifikat, signiert von dieser CA
  * Der Hostname `backend.<namespace>.svc` steht in den SANs. Genau diesen Namen ruft der Client spaeter auf

### Schritt 2: Node.js-Code als ConfigMap

Datei `server.js`:

```
# vi server.js
const https = require('https');
const fs = require('fs');
https.createServer({ key: fs.readFileSync('/tls/tls.key'), cert: fs.readFileSync('/tls/tls.crt') },
  (req, res) => res.end('hallo vom backend\n')).listen(8443, () => console.log('backend lauscht auf 8443'));
```

Datei `client.js`:

```
# vi client.js
const https = require('https');
https.get('https://' + process.env.TARGET + ':8443/', (res) => {
  let b = ''; res.on('data', d => b += d);
  res.on('end', () => console.log('OK:', res.statusCode, b.trim()));
}).on('error', (e) => { console.error('FEHLER:', e.code); process.exit(1); });
```

```
kubectl -n $USER create configmap node-code --from-file=server.js --from-file=client.js
```

### Schritt 3: CA als ConfigMap, Server-Zertifikat als Secret

```
kubectl -n $USER create configmap firmen-ca --from-file=ca.crt=ca.crt
kubectl -n $USER create secret tls backend-tls --cert=tls.crt --key=tls.key
```

  * Die CA ist oeffentlich, deshalb reicht eine ConfigMap
  * Der Schluessel ist geheim, deshalb ein Secret

### Schritt 4: Backend ausrollen

Datei `backend.yml`:

```
# vi backend.yml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: backend
spec:
  replicas: 1
  selector:
    matchLabels: {app: backend}
  template:
    metadata:
      labels: {app: backend}
    spec:
      containers:
        - name: node
          image: node:20-alpine
          command: ["node", "/app/server.js"]
          ports:
            - containerPort: 8443
          volumeMounts:
            - {name: code, mountPath: /app}
            - {name: tls, mountPath: /tls, readOnly: true}
      volumes:
        - name: code
          configMap: {name: node-code}
        - name: tls
          secret: {secretName: backend-tls}
---
apiVersion: v1
kind: Service
metadata:
  name: backend
spec:
  selector: {app: backend}
  ports:
    - port: 8443
      targetPort: 8443
```

```
kubectl -n $USER apply -f backend.yml
kubectl -n $USER rollout status deploy/backend
kubectl -n $USER logs deploy/backend
```

Erwartet: `backend lauscht auf 8443`

### Schritt 5: Client ohne CA (Fehlerfall)

Datei `client-ohne.yml`:

```
# vi client-ohne.yml
apiVersion: v1
kind: Pod
metadata:
  name: client-ohne
spec:
  restartPolicy: Never
  containers:
    - name: node
      image: node:20-alpine
      command: ["node", "/app/client.js"]
      env:
        - {name: TARGET, value: "backend.tln1.svc"}
      volumeMounts:
        - {name: code, mountPath: /app}
  volumes:
    - name: code
      configMap: {name: node-code}
```

Bei `TARGET` den eigenen Namespace eintragen (`backend.<dein-benutzer>.svc`).

```
kubectl -n $USER apply -f client-ohne.yml
sleep 10
kubectl -n $USER logs client-ohne
```

Erwartet:

```
FEHLER: UNABLE_TO_VERIFY_LEAF_SIGNATURE
```

Der Client kennt die CA nicht und lehnt das Zertifikat ab.

### Schritt 6: Client mit CA

Datei `client-mit.yml`:

```
# vi client-mit.yml
apiVersion: v1
kind: Pod
metadata:
  name: client-mit
spec:
  restartPolicy: Never
  containers:
    - name: node
      image: node:20-alpine
      command: ["node", "/app/client.js"]
      env:
        - {name: TARGET, value: "backend.tln1.svc"}
        - {name: NODE_EXTRA_CA_CERTS, value: /etc/firmen-ca/ca.crt}
      volumeMounts:
        - {name: code, mountPath: /app}
        - {name: ca, mountPath: /etc/firmen-ca, readOnly: true}
  volumes:
    - name: code
      configMap: {name: node-code}
    - name: ca
      configMap: {name: firmen-ca}
```

```
kubectl -n $USER apply -f client-mit.yml
sleep 10
kubectl -n $USER logs client-mit
```

Erwartet:

```
OK: 200 hallo vom backend
```

  * Node.js liest die CA aus `NODE_EXTRA_CA_CERTS`. Die Variable `SSL_CERT_FILE` ignoriert Node.js (lokal getestet: der Client scheitert damit weiter mit `UNABLE_TO_VERIFY_LEAF_SIGNATURE`)
  * Laut Node-Doku ergaenzt `NODE_EXTRA_CA_CERTS` die eingebauten CAs, es ersetzt sie nicht
  * Ruft der Client die Pod-IP statt `backend.<namespace>.svc` auf, scheitert er mit `ERR_TLS_CERT_ALTNAME_INVALID` (lokal getestet), weil die IP nicht in den SANs steht

### Schritt 7: Reihenfolge-Fehler zeigen

Ein Pod, der eine noch nicht vorhandene ConfigMap einbindet. In `client-mit.yml` den Namen `firmen-ca` durch `firmen-ca-neu` ersetzen,
den Pod unter dem Namen `client-zu-frueh` anlegen und pruefen:

```
kubectl -n $USER get pod client-zu-frueh
kubectl -n $USER describe pod client-zu-frueh | grep FailedMount
```

Erwartet: Status `ContainerCreating`, Event `MountVolume.SetUp failed for volume "ca" : configmap "firmen-ca-neu" not found`

Jetzt die ConfigMap nachziehen:

```
kubectl -n $USER create configmap firmen-ca-neu --from-file=ca.crt=ca.crt
sleep 40
kubectl -n $USER logs client-zu-frueh
```

Der Pod startet von selbst und liefert `OK: 200 hallo vom backend`. Die falsche Reihenfolge richtet also keinen dauerhaften Schaden an,
aber der Rollout haengt, bis die Objekte da sind. Eine Pipeline legt sie deshalb vor dem Deployment an.

## Teil B: Pipeline, die erst prueft und dann ausrollt

Der Pod soll erst ausgerollt werden, wenn das Zertifikat in Ordnung ist.

### Voraussetzungen

  * File-Variablen unter Settings > CI/CD > Variables, Typ `File`: `CA_CRT`, `TLS_CRT`, `TLS_KEY`
  * Der Job braucht Zugriff auf den Cluster: Kubernetes-Runner im Cluster (Block 4) oder eine File-Variable `KUBECONFIG`
  * Variable `TLS_KEY` als Masked und Protected anlegen

### Pipeline

```
stages:
  - pretest
  - config
  - deploy

variables:
  APP_HOST: backend.tln1.svc
  MIN_TAGE: "14"

zertifikat-pruefen:
  stage: pretest
  image: alpine:3.20
  script:
    - apk add --no-cache openssl
    - openssl x509 -in "$CA_CRT" -noout -subject -enddate
    - openssl x509 -in "$CA_CRT" -noout -checkend $((MIN_TAGE*86400))
    - openssl x509 -in "$TLS_CRT" -noout -subject -enddate
    - openssl x509 -in "$TLS_CRT" -noout -checkend $((MIN_TAGE*86400))
    - openssl x509 -in "$TLS_CRT" -noout -checkhost "$APP_HOST" | grep -q "does match"
    - test "$(openssl x509 -in "$TLS_CRT" -noout -pubkey | openssl sha256)" = "$(openssl pkey -in "$TLS_KEY" -pubout | openssl sha256)"
    - openssl verify -CAfile "$CA_CRT" "$TLS_CRT"

config-anlegen:
  stage: config
  image:
    name: bitnami/kubectl:latest
    entrypoint: [""]
  script:
    - kubectl -n $NAMESPACE create configmap firmen-ca --from-file=ca.crt="$CA_CRT" --dry-run=client -o yaml | kubectl apply -f -
    - kubectl -n $NAMESPACE create secret tls backend-tls --cert="$TLS_CRT" --key="$TLS_KEY" --dry-run=client -o yaml | kubectl apply -f -

deploy:
  stage: deploy
  image:
    name: bitnami/kubectl:latest
    entrypoint: [""]
  script:
    - kubectl -n $NAMESPACE apply -f backend.yml
    - kubectl -n $NAMESPACE rollout status deploy/backend
```

  * `zertifikat-pruefen` prueft in dieser Reihenfolge: CA laeuft nicht ab, Server-Zertifikat laeuft nicht ab, Hostname passt, Schluessel passt zum Zertifikat, Kette ist durch die CA gedeckt
  * `-checkhost` gibt auch bei falschem Hostnamen Exit-Code 0 zurueck, deshalb das `grep -q "does match"`
  * Schlaegt ein Befehl fehl, wird die Stage `config` nie erreicht. Es entstehen weder ConfigMap noch Secret noch Pod
  * `--dry-run=client -o yaml | kubectl apply -f -` macht das Anlegen wiederholbar (bei jeder Erneuerung neu ausfuehrbar)
  * Nach dem Austausch des Zertifikats laden die Pods das Secret nicht von selbst neu: `kubectl rollout restart deploy/backend`

## Teststand

  * Getestet auf dem Kubernetes-Cluster `sab-training` (DigitalOcean): Teil A komplett (Backend, Client ohne CA, Client mit CA, Reihenfolge-Fehler mit Nachziehen der ConfigMap)
  * Lokal getestet: Node.js mit privater CA (ohne CA, mit `NODE_EXTRA_CA_CERTS`, falscher Hostname, `SSL_CERT_FILE` wirkungslos) und die einzelnen openssl-Pruefungen aus dem Pretest (Ablauf, Hostname, Schluessel, Kette)
  * Nicht getestet: die Pipeline in Teil B auf gitlab.com, und alles auf OpenShift

## Hinweise fuer OpenShift

  * `kubectl` wird zu `oc`. ConfigMap, Secret und der Mount sind identisch
  * Pods laufen standardmaessig mit zufaelliger Nutzer-ID ohne Root. Eingebundene ConfigMaps und Secrets sind trotzdem lesbar. Probleme gibt es nur, wenn ein Pod selbst in einen System-Truststore schreiben will
  * Das Image `node:20-alpine` kann an Registry-Richtlinien scheitern, dann ein freigegebenes Node-Image verwenden
  * Fuer Zertifikate, die der Cluster selbst ausstellt, braucht es keine eigene CA: Annotation `service.beta.openshift.io/serving-cert-secret-name` am Service, CA aus `service-ca.crt` im Pod

## Aufraeumen

```
kubectl -n $USER delete deploy/backend svc/backend pod/client-ohne pod/client-mit pod/client-zu-frueh
kubectl -n $USER delete configmap/node-code configmap/firmen-ca configmap/firmen-ca-neu secret/backend-tls
```
