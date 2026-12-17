# Artefakt-Speicher am GitLab-Server konfigurieren (Admin)

![Zwei Speicher, zwei Stellen zum Einstellen](bilder/artefakt-speicher-admin.svg)

## Hintergrund

  * Diese Einstellung geht nur auf einem **selbst betriebenen** GitLab, nicht auf gitlab.com.
  * Ohne Einstellung liegen Artifacts lokal auf dem GitLab-Server unter `/var/opt/gitlab/gitlab-rails/shared/artifacts`.
  * Der Cache wird getrennt davon am Runner eingestellt: [Gemeinsamer Cache ueber S3](03-gemeinsamer-cache-s3.md)

## Variante A: nur den lokalen Pfad aendern

z.B. auf eine groessere Platte:

```
# vi /etc/gitlab/gitlab.rb
gitlab_rails['artifacts_path'] = "/mnt/storage/artifacts"
```

```
sudo gitlab-ctl reconfigure
```

Vorhandene Dateien werden dabei nicht automatisch verschoben.

## Variante B: Object Storage (Linux-Paket)

Vorher die Buckets anlegen. Beispiel fuer AWS S3:

```
# vi /etc/gitlab/gitlab.rb
gitlab_rails['object_store']['enabled'] = true
gitlab_rails['object_store']['connection'] = {
  'provider' => 'AWS',
  'region' => 'eu-central-1',
  'aws_access_key_id' => '<KEY>',
  'aws_secret_access_key' => '<SECRET>'
}
gitlab_rails['object_store']['objects']['artifacts']['bucket'] = 'gitlab-artifacts'
```

Fuer MinIO oder anderen S3-kompatiblen Speicher kommen in `connection` dazu:

```
  'endpoint' => 'https://minio.example.com:9000',
  'path_style' => true
```

Die zentrale Konfiguration gilt fuer alle Objekttypen (LFS, Uploads, Packages usw.).
Jeder Typ braucht einen eigenen Bucket oder muss abgeschaltet werden, z.B.:

```
gitlab_rails['object_store']['objects']['lfs']['enabled'] = false
```

Aktivieren:

```
sudo gitlab-ctl reconfigure
```

## Variante C: Helm Chart

```
# object_storage.yaml
provider: AWS
region: eu-central-1
aws_access_key_id: <KEY>
aws_secret_access_key: <SECRET>
```

```
kubectl create secret generic -n <namespace> gitlab-object-storage --from-file=connection=object_storage.yaml
```

```
# gitlab_values.yaml (Ausschnitt)
global:
  appConfig:
    object_store:
      enabled: true
      connection:
        secret: gitlab-object-storage
    artifacts:
      bucket: gitlab-artifacts
```

```
helm upgrade -n <namespace> -f gitlab_values.yaml gitlab gitlab/gitlab
```

## Vorhandene Artifacts umziehen (Linux-Paket)

```
sudo gitlab-rake gitlab:artifacts:migrate
```

Die Migration laeuft im Hintergrund, ohne Downtime.

## Pruefen

```
sudo gitlab-psql
```

```
SELECT count(*) AS total,
       sum(case when file_store = '1' then 1 else 0 end) AS filesystem,
       sum(case when file_store = '2' then 1 else 0 end) AS objectstg
FROM p_ci_job_artifacts;
```

`filesystem` sollte 0 sein. Danach eine Pipeline mit `artifacts` starten und im Bucket nachsehen.

## Gut zu wissen

  * `proxy_download = false` (wie im Helm-Beispiel der GitLab-Doku): Downloads gehen direkt vom Object Storage an den Client. Browser und Runner muessen ihn erreichen koennen.
  * Was im Object Storage liegt, muss separat gesichert werden.
  * Wie lange Artifacts bleiben, steuert `artifacts:expire_in` in der Pipeline bzw. die Standard-Ablaufzeit in den Admin-Einstellungen.

## Referenzen

  * https://docs.gitlab.com/administration/cicd/job_artifacts/
  * https://docs.gitlab.com/administration/object_storage/
