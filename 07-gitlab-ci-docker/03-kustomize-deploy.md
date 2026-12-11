# Uebung: Mit Kustomize auf den Cluster ausrollen

## Ziel

Du rollst eine kleine Web-Seite (nginx) mit Kustomize auf den Kubernetes-Cluster aus: erst von Hand,
dann per Pipeline. Es gibt eine gemeinsame `base` und zwei Varianten (`overlays`): `dev` und `prod`.

| Schritt | Wer | Womit |
|---------|-----|-------|
| Manifeste pruefen | Job `validate` | `kubectl kustomize` |
| dev ausrollen | Job `deploy-dev` | `kubectl apply -k`, automatisch |
| prod ausrollen | Job `deploy-prod` | `kubectl apply -k`, per Klick (manual) |

## Hintergrund: Was ist Kustomize?

Kustomize erzeugt aus einer **Base** (gemeinsame YAML-Dateien) und **Overlays** (nur die Unterschiede)
fertige Manifeste. Es braucht keine Vorlagensprache, die YAML-Dateien bleiben normales Kubernetes-YAML.
`kubectl` kann es direkt: `kubectl kustomize <ordner>` zeigt das Ergebnis, `kubectl apply -k <ordner>` rollt es aus.

| Overlay | Name | Replicas | nginx-Version |
|---------|------|----------|---------------|
| `dev` | `dev-web` | 1 | 1.27-alpine (aus der Base) |
| `prod` | `prod-web` | 2 | 1.28-alpine (im Overlay ueberschrieben) |

Beide Varianten laufen in deinem Namespace nebeneinander. Der Namensprefix (`dev-`, `prod-`) verhindert Kollisionen.

## Voraussetzung

  * Kubernetes-Runner aus Block 4 ("Kubernetes-Runner im Cluster installieren") mit Tag `k8s-training`, dem Projekt zugewiesen
  * Zugang zur Bastion mit `kubectl` (Benutzer `tlnN`, Kubeconfig in `~/.kube/config`)
  * Ein neues Projekt `kustomize-training`

## Pro Teilnehmer ein Namespace

Alle arbeiten auf demselben Cluster (`sab-training`), aber jeder in seinem eigenen Namespace `tln1` bis `tln12`
(`$USER` auf der Bastion). Die Namen `dev-web` und `prod-web` gibt es deshalb bei jedem Teilnehmer, ohne dass es kollidiert.
Der Job laeuft im Runner-Namespace des Teilnehmers und rollt auch dorthin aus. Das Projekt muss dem **eigenen** Runner zugewiesen sein.
Pro Teilnehmer entstehen 3 kleine nginx-Pods (1 dev, 2 prod).

## Schritt 1: Dateien anlegen

Lege im Projekt diese Dateien an (Web IDE oder `git`). Die Struktur:

```
base/
  deployment.yml
  service.yml
  index.html
  kustomization.yml
overlays/
  dev/kustomization.yml
  prod/kustomization.yml
```

`base/index.html`

```
<h1>Hallo aus Kustomize</h1>
<p>Version: base</p>
```

`base/deployment.yml`

```
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
spec:
  replicas: 1
  selector:
    matchLabels:
      app: web
  template:
    metadata:
      labels:
        app: web
    spec:
      containers:
        - name: nginx
          image: nginx:1.27-alpine
          ports:
            - containerPort: 80
          volumeMounts:
            - name: html
              mountPath: /usr/share/nginx/html
      volumes:
        - name: html
          configMap:
            name: web-html
```

`base/service.yml`

```
apiVersion: v1
kind: Service
metadata:
  name: web
spec:
  selector:
    app: web
  ports:
    - port: 80
      targetPort: 80
```

`base/kustomization.yml`

```
resources:
  - deployment.yml
  - service.yml
configMapGenerator:
  - name: web-html
    files:
      - index.html
```

Der `configMapGenerator` macht aus `index.html` eine ConfigMap und haengt einen Hash an den Namen
(`web-html-9922g9h2h7`). Aendert sich die Datei, aendert sich der Hash, und Kubernetes startet die Pods neu.

`overlays/dev/kustomization.yml`

```
resources:
  - ../../base
namePrefix: dev-
labels:
  - pairs:
      umgebung: dev
    includeSelectors: true
```

`overlays/prod/kustomization.yml`

```
resources:
  - ../../base
namePrefix: prod-
labels:
  - pairs:
      umgebung: prod
    includeSelectors: true
replicas:
  - name: web
    count: 2
images:
  - name: nginx
    newTag: 1.28-alpine
```

## Schritt 2: Von Hand ausrollen (Bastion)

Hole die Dateien auf die Bastion (`git clone` mit deinem Projekt) und wechsle in den Ordner.

Erst anschauen, was Kustomize erzeugt:

```
kubectl kustomize overlays/dev
kubectl kustomize overlays/prod | grep -E "name:|replicas|image:"
```

Dann ausrollen und pruefen:

```
kubectl apply -k overlays/dev
kubectl apply -k overlays/prod
kubectl rollout status deploy/dev-web
kubectl rollout status deploy/prod-web
kubectl get deploy,svc,pods -L umgebung
```

Erwartet: `dev-web` mit 1 Pod, `prod-web` mit 2 Pods, jeweils mit eigenem Service.

Antwort pruefen (Test-Pod im Cluster):

```
kubectl run curl --rm -i --restart=Never --image=alpine:3.20 -- wget -qO- http://dev-web
```

Erwartet: `<h1>Hallo aus Kustomize</h1>`

Aufraeumen vor dem naechsten Schritt:

```
kubectl delete -k overlays/dev
kubectl delete -k overlays/prod
```

## Schritt 3: Rechte fuer die Pipeline

Der Job laeuft als Pod in deinem Namespace und nutzt dessen ServiceAccount `default`. Der darf standardmaessig
nichts. Gib ihm im eigenen Namespace die Rolle `edit` (einmalig, auf der Bastion):

```
kubectl create rolebinding ci-deploy --clusterrole=edit --serviceaccount=$USER:default
```

Pruefen, ohne Pipeline:

```
kubectl auth can-i create deployments --as=system:serviceaccount:$USER:default
```

Erwartet: `yes`

`kubectl` im Job findet den Cluster und den Namespace von selbst (In-Cluster-Konfiguration). Es braucht
keine Kubeconfig und kein Passwort in GitLab.

## Schritt 4: Pipeline

Datei `.gitlab-ci.yml`:

```
stages:
  - validate
  - deploy

default:
  image: alpine/k8s:1.35.10
  tags:
    - k8s-training

validate:
  stage: validate
  script:
    - kubectl kustomize overlays/dev > /dev/null
    - kubectl kustomize overlays/prod > /dev/null

deploy-dev:
  stage: deploy
  script:
    - kubectl apply -k overlays/dev
    - kubectl rollout status deploy/dev-web --timeout=120s

deploy-prod:
  stage: deploy
  when: manual
  script:
    - kubectl apply -k overlays/prod
    - kubectl rollout status deploy/prod-web --timeout=120s
```

`alpine/k8s` enthaelt `kubectl`, `kustomize` und `helm`. Die Version passt zum Cluster (1.35).

## Schritt 5: Ergebnis pruefen

  * Pipeline starten (Push). `validate` und `deploy-dev` laufen, `deploy-prod` wartet auf den Klick
  * Im Log von `deploy-dev`: `deployment "dev-web" successfully rolled out`
  * Bei `deploy-prod` auf Play klicken
  * Auf der Bastion: `kubectl get deploy,pods -L umgebung`

## Schritt 6: Neue Version ausrollen

  * `base/index.html` aendern, z. B. `<p>Version: 2</p>`
  * Push, `deploy-dev` laeuft
  * Auf der Bastion: `kubectl get cm`. Es gibt jetzt eine **zweite** ConfigMap `dev-web-html-<neuer Hash>`
  * `kubectl rollout history deploy/dev-web` zeigt eine neue Revision, die Pods wurden ersetzt

## Fehlerfall: Fehler im Manifest

  * In `overlays/dev/kustomization.yml` den Pfad `../../base` auf `../../basis` aendern, Push
  * Der Job `validate` schlaegt fehl, die Deploy-Jobs starten nicht. `kubectl kustomize` meldet, dass der Ordner nicht existiert
  * Wieder zurueckaendern

## Fehlerfall: Rechte fehlen

  * Auf der Bastion: `kubectl delete rolebinding ci-deploy`, dann den Job `deploy-dev` erneut starten
  * Der Job schlaegt fehl mit `forbidden: User "system:serviceaccount:tlnN:default" cannot ...`
  * Mit dem Befehl aus Schritt 3 die Rolle wieder anlegen und Job wiederholen

## Hinweise

  * Alte ConfigMaps (frueherer Hash) bleiben stehen. Kustomize raeumt sie nicht auf. Mit `kubectl apply -k ... --prune -l umgebung=dev` laesst sich das automatisieren, das ist aber nur mit Vorsicht einzusetzen
  * Die Rolle `edit` fuer den ServiceAccount `default` gilt fuer **alle** Pods im Namespace. Fuer echte Projekte einen eigenen ServiceAccount mit minimalen Rechten anlegen
  * Statt `kubectl kustomize` kann man auch das Programm `kustomize build` nehmen (im Image `alpine/k8s` enthalten)
  * Die Image-Version laesst sich in der Pipeline setzen: `cd overlays/prod && kustomize edit set image nginx=nginx:1.28-alpine`

## Aufraeumen

```
kubectl delete -k overlays/dev
kubectl delete -k overlays/prod
kubectl delete rolebinding ci-deploy
```
