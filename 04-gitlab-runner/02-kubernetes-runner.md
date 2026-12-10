# Uebung: Kubernetes-Runner im Cluster installieren

![Kubernetes-Runner](bilder/kubernetes-runner.svg)

## Ziel

Du installierst einen eigenen GitLab Runner mit dem Executor `kubernetes` in einen
gemeinsamen Cluster. Danach startet jeder Job deiner Pipeline einen eigenen Pod.

## Voraussetzung

  * Zugang zur Bastion `client-sab` (Benutzer `tln1` bis `tln12`, `kubectl` und `helm` sind installiert)
  * Dein gitlab.com-Account (`training.tn1` bis `training.tn12`)
  * Der Trainer hat den Cluster `sab-training` angelegt. Die Kubeconfig liegt auf der Bastion unter `/tmp/config`

## Hintergrund

  * Der Runner laeuft selbst als **Pod** im Cluster (Manager). Er fragt gitlab.com nach Jobs. Es muss also nichts von aussen in den Cluster hinein, nur ausgehend https
  * Fuer **jeden Job** startet er einen neuen Pod mit zwei Containern: `build` (dein `image:`) und `helper` (holt den Code, laedt Artefakte)
  * Nach dem Job wird der Pod wieder geloescht
  * Der Cluster ist **geteilt**. Jeder arbeitet nur in seinem eigenen Namespace, benannt wie dein Benutzer (`tln1`, `tln2`, ...)

## Schritt 1: Projekt und Runner auf gitlab.com anlegen

  1. Neues leeres Projekt anlegen, z.B. `k8s-runner`
  1. **Settings** -> **CI/CD** -> **Runners** -> **New project runner**
     * Tags: `k8s-training`
     * "Run untagged jobs" abwaehlen
     * **Create runner**
  1. GitLab zeigt einen Token (beginnt mit `glrt-`). Kopieren, er wird nur einmal angezeigt

## Schritt 2: Auf der Bastion anmelden und Cluster pruefen

```
mkdir -p ~/.kube
cp /tmp/config ~/.kube/config
kubectl get nodes
```

Erwartet: drei Nodes im Status `Ready`.

## Schritt 3: Namespace und Secret

Der Namespace heisst wie dein Benutzer. Das Secret enthaelt den Runner-Token.
Ersetze `glrt-...` durch deinen Token.

```
kubectl create namespace $USER
kubectl -n $USER create secret generic runner-token --from-literal=runner-token="glrt-..." --from-literal=runner-registration-token=""
```

  * Der Token steht danach in deiner Shell-History. Fuer die Uebung ist das ok, im Alltag den Token ueber eine Datei oder ein Secret-Tool uebergeben

## Schritt 4: Runner per Helm installieren

Datei `values.yml` anlegen:

```
cat > values.yml <<'EOF'
gitlabUrl: https://gitlab.com
runners:
  secret: runner-token
rbac:
  create: true
serviceAccount:
  create: true
EOF
```

Installieren:

```
helm repo add gitlab https://charts.gitlab.io
helm repo update
helm install gitlab-runner gitlab/gitlab-runner -n $USER -f values.yml --wait
kubectl -n $USER get pods
```

Erwartet: ein Pod `gitlab-runner-...` mit `1/1 Running`.

  * `runners.secret` verweist auf das Secret aus Schritt 3
  * Tags und "Run untagged jobs" stehen nicht in `values.yml`, die hast du schon auf gitlab.com beim Anlegen des Runners festgelegt

## Schritt 5: Runner auf gitlab.com pruefen

**Settings** -> **CI/CD** -> **Runners**: dein Runner steht mit gruenem Punkt (online) in der Liste.
Erscheint er nicht, mit `kubectl -n $USER logs deploy/gitlab-runner` in den Log schauen.

## Schritt 6: Pipeline mit Tag

Datei `.gitlab-ci.yml` im Projekt:

```
stages:
  - test

hallo-kubernetes:
  stage: test
  tags:
    - k8s-training
  image: alpine:3.20
  script:
    - echo "Pod-Name $(hostname)"
    - echo "Runner $CI_RUNNER_DESCRIPTION"
    - sleep 40
```

  * Der Job laeuft nur auf Runnern mit dem Tag `k8s-training`, also auf deinem
  * `sleep 40` haelt den Pod lange genug am Leben, damit du ihn sehen kannst

## Schritt 7: Den Job-Pod beobachten

Waehrend die Pipeline laeuft, in der Bastion:

```
kubectl -n $USER get pods
```

Erwartet: neben dem Runner-Pod gibt es einen zweiten Pod `runner-...-concurrent-0-...` mit `2/2 Running`
(Container `build` und `helper`). Nach dem Job verschwindet er (`Terminating`).

Im Job-Log auf gitlab.com stehen zum Beispiel:

  * `Preparing the "kubernetes" executor`
  * `Using Kubernetes namespace: tln1`
  * `Using Kubernetes executor with image alpine:3.20`

## Hinweise

  * Der Cluster hat eine gemeinsame Kubeconfig mit Admin-Rechten. Arbeite nur in deinem eigenen Namespace
  * Der Pod braucht ausgehenden Zugriff auf gitlab.com und auf die Registry, aus der das `image:` kommt
  * Auf OpenShift laufen Pods standardmaessig mit zufaelliger Nutzer-ID ohne Root. Dann scheitert z.B. `apk add` im Job. Ein Image mit vorinstallierten Werkzeugen loest das
  * Der Job braucht `tags:`, sonst nimmt ihn ein anderer Runner oder er bleibt haengen (siehe Seite "Runner, Executors und Tags")
  * Getestet mit gitlab-runner 19.6.2 (Chart `gitlab-runner` 0.95.2), Kubernetes 1.35.10 auf DOKS und Helm 4.3.3 auf der Bastion

## Aufraeumen

```
helm uninstall gitlab-runner -n $USER
kubectl delete namespace $USER
```

Danach auf gitlab.com unter **Settings** -> **CI/CD** -> **Runners** den Runner loeschen.
