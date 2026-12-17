# Gemeinsamer Cache fuer alle Runner ueber S3

![Gemeinsamer Cache ueber S3](bilder/gemeinsamer-cache-s3.svg)

## Hintergrund

  * Die Jobs einer Pipeline koennen auf **verschiedenen Runnern** laufen.
  * Ohne Einstellung liegt der Cache lokal auf dem jeweiligen Runner. Der naechste Runner findet ihn nicht.
  * Loesung: Alle Runner legen den Cache in **denselben S3-Bucket**.
  * Eingestellt wird das **im Runner** (`config.toml`), nicht in der `.gitlab-ci.yml`.
  * Die Shared Runner von gitlab.com haben bereits einen gemeinsamen Cache. Die Anleitung ist fuer **eigene Runner**.

## Voraussetzungen

  * Zwei eigene Runner fuer dasselbe Projekt, einer mit dem Tag `runner-a`, einer mit `runner-b`
  * Ein S3-Bucket (AWS) oder ein S3-kompatibler Speicher (z.B. MinIO, Ceph, DO Spaces)
  * Access Key und Secret Key mit Zugriff nur auf diesen Bucket

## Schritt 1: Bucket anlegen

Beispiel mit der AWS CLI. Der Bucket-Name muss weltweit eindeutig sein.

```
aws s3 mb s3://<dein-runner-cache> --region eu-central-1
```

Der Key braucht auf diesem Bucket:

```
s3:GetObject
s3:GetObjectVersion
s3:PutObject
s3:DeleteObject
s3:ListBucket
```

## Schritt 2: config.toml auf BEIDEN Runnern anpassen

```
# vi /etc/gitlab-runner/config.toml
# nur den Cache-Teil im vorhandenen [[runners]]-Block ergaenzen
[[runners]]
  [runners.cache]
    Type = "s3"
    Shared = true
    [runners.cache.s3]
      ServerAddress = "s3.amazonaws.com"
      AccessKey = "<ACCESS_KEY>"
      SecretKey = "<SECRET_KEY>"
      BucketName = "<dein-runner-cache>"
      BucketLocation = "eu-central-1"
```

Fuer MinIO oder anderen S3-kompatiblen Speicher:

```
    [runners.cache.s3]
      ServerAddress = "minio.example.com:9000"
      AccessKey = "<ACCESS_KEY>"
      SecretKey = "<SECRET_KEY>"
      BucketName = "runner-cache"
      # nur wenn MinIO ohne https laeuft:
      Insecure = true
```

Die Adresse muss auch aus den **Job-Containern** erreichbar sein, nicht nur vom Runner.
`localhost` funktioniert deshalb nicht.

Der Runner laedt die `config.toml` selbst neu. Pruefen:

```
gitlab-runner verify
```

## Was macht Shared = true?

| Einstellung | Pfad im Bucket | Ergebnis |
|-------------|----------------|----------|
| Shared = false (Standard) | runner/<kurz-token>/project/<id>/<key> | Cache nur fuer Runner mit demselben Token |
| Shared = true | project/<id>/<key> | alle Runner mit diesem Bucket nutzen ihn |

Die Projekte bleiben getrennt, weil die Projekt-ID im Pfad steht.

## Schritt 3: Pipeline zum Testen

```
# .gitlab-ci.yml
stages:
  - fuellen
  - nutzen

default:
  image: alpine:3.22
  cache:
    key: demo-cache
    paths:
      - cache/

cache-fuellen:
  stage: fuellen
  tags:
    - runner-a
  script:
    - mkdir -p cache
    - echo "geschrieben in Pipeline $CI_PIPELINE_IID auf $CI_RUNNER_DESCRIPTION" > cache/info.txt

cache-nutzen:
  stage: nutzen
  tags:
    - runner-b
  script:
    - echo "ich laufe auf $CI_RUNNER_DESCRIPTION"
    - cat cache/info.txt
```

## Schritt 4: Ergebnis pruefen

  * Job `cache-fuellen`: im Log steht `Uploading cache.zip to ...` und `Created cache`
  * Job `cache-nutzen`: im Log steht `Downloading cache.zip from ...`, `cat` zeigt die Zeile von Runner A

## Typische Fehler

| Meldung / Verhalten | Ursache |
|---------------------|---------|
| No URL provided, cache will not be uploaded to shared cache server | `[runners.cache]` fehlt oder ist auf diesem Runner unvollstaendig |
| Upload mit 403 | Key, Secret oder Rechte auf dem Bucket falsch |
| Timeout oder connection refused | S3-Adresse aus dem Job nicht erreichbar |
| cat: cache/info.txt: No such file | `Shared = true` fehlt auf einem Runner, oder anderer Bucket |

Ein fehlender Cache laesst den Job selbst **nicht** fehlschlagen.
Hier wird er nur rot, weil `cat` die Datei erwartet.

## Gut zu wissen

  * Geschuetzte und ungeschuetzte Branches nutzen standardmaessig **getrennte** Caches.
  * GitLab raeumt den Bucket nicht auf. Dafuer im Bucket eine Lifecycle-Regel setzen (z.B. Objekte nach 30 Tagen loeschen).
  * Alle Runner mit gemeinsamem Cache sollten gleich vertrauenswuerdig sein: Ein Job kann Inhalte schreiben, die ein anderer ausfuehrt.
  * Was der naechste Job unbedingt braucht, gehoert in `artifacts`, nicht in `cache`.

## Aufraeumen

```
aws s3 rb s3://<dein-runner-cache> --force
```

Danach den `[runners.cache]`-Teil wieder aus der `config.toml` entfernen.

## Referenzen

  * https://docs.gitlab.com/runner/configuration/advanced-configuration/#the-runnerscache-section
  * https://docs.gitlab.com/runner/configuration/speed_up_job_execution/
  * https://docs.gitlab.com/ci/caching/
