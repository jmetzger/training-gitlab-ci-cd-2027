# Artefakt-Backends: Geht auch Artifactory?

![Artifactory ist kein Backend, sondern ein Ziel](bilder/artifactory-artefakt-backend.svg)

## Kurze Antwort

  * **Als Speicher-Backend fuer GitLab-Artifacts: nein.**
  * **Als Ziel, in das ein Job hochlaedt: ja.**

## Welche Backends gibt es?

Das Backend stellt der Admin **am GitLab-Server** ein, nicht in der `.gitlab-ci.yml`.
Auf gitlab.com ist es fest vorgegeben.

| Backend | provider in gitlab.rb |
|---------|-----------------------|
| Lokales Dateisystem (Standard) | keiner |
| AWS S3 | AWS |
| S3-kompatibel (z.B. MinIO, Ceph) | AWS plus endpoint |
| Google Cloud Storage | Google |
| Azure Blob Storage | AzureRM |

Beispiel fuer MinIO (selbst betriebenes GitLab, Linux-Paket):

```
# /etc/gitlab/gitlab.rb
gitlab_rails['object_store']['enabled'] = true
gitlab_rails['object_store']['connection'] = {
  'provider' => 'AWS',
  'region' => 'us-east-1',
  'aws_access_key_id' => '<KEY>',
  'aws_secret_access_key' => '<SECRET>',
  'endpoint' => 'https://minio.example.com:9000',
  'path_style' => true
}
gitlab_rails['object_store']['objects']['artifacts']['bucket'] = 'gitlab-artifacts'
```

```
sudo gitlab-ctl reconfigure
sudo gitlab-rake gitlab:artifacts:migrate
```

Die zentrale Konfiguration gilt auch fuer LFS, Uploads, Packages usw.
Jeder Typ braucht einen eigenen Bucket oder muss deaktiviert werden.

## Warum geht Artifactory nicht als Backend?

  * GitLab braucht einen **Object Storage** und spricht dafuer nur die Schnittstellen von S3 (bzw. S3-kompatibel), Google Cloud Storage und Azure Blob.
  * Artifactory ist ein **Repository Manager** mit eigener REST-API und Repository-Typen (Maven, PyPI, Docker, Generic ...). In der GitLab-Doku ist es nicht als Speicher aufgefuehrt.
  * S3 kommt bei Artifactory in der **anderen Richtung** vor: Artifactory kann seine eigenen Dateien in S3 ablegen. Damit wird es nicht selbst zum S3-Speicher fuer GitLab.
  * Auch "S3-kompatibel" reicht nicht immer: GitLab verlangt u.a. vorsignierte URLs und Multipart-Uploads.
  * Fuer den **Cache** gilt dasselbe: Der Runner kennt als gemeinsamen Cache nur s3, gcs und azure.

Wenn beide denselben Speicher nutzen sollen: GitLab und Artifactory koennen beide
auf demselben S3 bzw. MinIO liegen, jeweils mit eigenem Bucket.

## So geht es: aus dem Job hochladen

In Artifactory ein **Generic**-Repository anlegen, z.B. `demo-generic-local`.

In GitLab unter **Settings > CI/CD > Variables**:

| Variable | Wert | Optionen |
|----------|------|----------|
| ARTIFACTORY_URL | https://firma.jfrog.io/artifactory | |
| ARTIFACTORY_TOKEN | Access Token aus Artifactory | Masked, ggf. Protected |

```
# .gitlab-ci.yml
stages:
  - build
  - publish

build-job:
  stage: build
  script:
    - mkdir -p dist
    - echo "Build $CI_PIPELINE_IID" > dist/app.txt
    - tar czf app.tar.gz dist
  artifacts:
    paths:
      - app.tar.gz
    expire_in: 1 day

publish-job:
  stage: publish
  image: alpine:3.22
  before_script:
    - apk add --no-cache curl
  script:
    - 'curl --fail -H "Authorization: Bearer $ARTIFACTORY_TOKEN" -T app.tar.gz "$ARTIFACTORY_URL/demo-generic-local/$CI_PROJECT_NAME/$CI_PIPELINE_IID/app.tar.gz"'
```

Die GitLab-Artifacts reichen die Datei nur von Stage zu Stage weiter (hier 1 Tag).
Dauerhaft liegt sie in Artifactory.

## Alternative: JFrog CLI

```
publish-job:
  stage: publish
  image:
    name: releases-docker.jfrog.io/jfrog/jfrog-cli-v2-jf:latest
    entrypoint: [""]
  script:
    - jf rt upload app.tar.gz "demo-generic-local/$CI_PROJECT_NAME/$CI_PIPELINE_IID/" --url="$ARTIFACTORY_URL" --access-token="$ARTIFACTORY_TOKEN"
```

## Java und Python

  * Maven / Gradle: Artifactory-Repository in `settings.xml` bzw. `build.gradle` eintragen, dann `mvn deploy` bzw. `gradle publish`
  * Python: `twine upload` in ein PyPI-Repository in Artifactory

## Referenzen

  * https://docs.gitlab.com/administration/object_storage/
  * https://docs.gitlab.com/administration/cicd/job_artifacts/
  * https://docs.gitlab.com/runner/configuration/advanced-configuration/
  * https://docs.jfrog.com/artifactory/docs/deploy-artifacts
