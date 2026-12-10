# Uebung: Jenkins-Pipeline mit Perl-Skripten nach GitLab CI migrieren

![Perl-Skripte nach GitLab CI umziehen](bilder/perl-pipeline-migrieren.svg)

## Ziel

  * Eine Jenkins-Pipeline, die vor allem Perl-Skripte aufruft, nach GitLab CI umziehen, **ohne die Skripte umzuschreiben**
  * Die Perl-Umgebung als Docker-Image bereitstellen (statt Perl und Module auf Agents zu pflegen)
  * Jenkins-Variablen (`BUILD_NUMBER`, `WORKSPACE`, `GIT_COMMIT`) in GitLab nachbilden
  * Dateien zwischen Jobs per Artefakt weitergeben und Testergebnisse anzeigen

## Hintergrund

Die Logik steckt bei solchen Setups in den Skripten. Jenkins ist nur der Aufrufer.
Deshalb gilt: **Skripte behalten, Aufrufer und Umgebung austauschen.**
Eine Umstellung der Skripte auf eine andere Sprache ist ein eigenes Projekt und gehoert nicht in die Migration.

Was sich aendert:

| Jenkins | GitLab CI |
|---------|-----------|
| Agent mit installiertem Perl | Docker-Image mit Perl und Modulen (`cpanfile`) |
| Variablen setzt Jenkins | `variables:` bildet sie nach |
| Workspace bleibt zwischen Stages erhalten | Jeder Job startet frisch, Dateien wandern als Artefakt |
| `junit 'report.xml'` | `artifacts: reports: junit:` |
| `when { branch 'main' }` | `rules: if:` |

## Schritt 1: Die Ausgangslage lesen

So sieht das Jenkinsfile aus. Es ruft nur drei Perl-Skripte auf:

```
pipeline {
  agent { label 'perl' }

  environment {
    DEPLOY_TARGET = 'dev'
  }

  stages {
    stage('Build') {
      steps {
        sh 'perl ci/scripts/build.pl'
        archiveArtifacts artifacts: 'dist/**'
      }
    }
    stage('Test') {
      steps {
        sh 'perl ci/scripts/test.pl'
      }
      post {
        always { junit 'report.xml' }
      }
    }
    stage('Deploy') {
      when { branch 'main' }
      steps {
        sh 'perl ci/scripts/deploy.pl --target $DEPLOY_TARGET'
      }
    }
  }
}
```

Die Skripte lesen Jenkins-Variablen aus der Umgebung. Das ist typisch:

  * `build.pl` braucht `BUILD_NUMBER`, `WORKSPACE`, `GIT_COMMIT` und schreibt `dist/build.json`
  * `test.pl` liest `dist/build.json`, schreibt `report.xml` (JUnit) und gibt einen Exit-Code zurueck
  * `deploy.pl` bekommt `--target` und liest `BUILD_NUMBER`

## Schritt 2: Projekt anlegen

  1. Neues leeres Projekt auf gitlab.com anlegen, z.B. `t-perl-migration`
  1. Im Projekt lokal oder ueber die Weboberflaeche (Web IDE) die folgenden Dateien anlegen:

```
.gitlab-ci.yml
ci/Dockerfile
ci/cpanfile
ci/scripts/build.pl
ci/scripts/test.pl
ci/scripts/deploy.pl
```

## Schritt 3: Perl-Umgebung und Skripte

`ci/cpanfile` listet die benoetigten CPAN-Module (hier zwei, bei euch sind es meist mehr):

```
requires 'Path::Tiny';
requires 'JSON::PP';
```

`ci/Dockerfile` baut daraus das Image:

```
FROM perl:5.40-slim
COPY ci/cpanfile /tmp/cpanfile
RUN cpanm --notest --installdeps /tmp && rm -rf /root/.cpanm
```

`ci/scripts/build.pl`:

```
use strict;
use warnings;
use Path::Tiny;
use JSON::PP;

# Typisches Jenkins-Skript: liest Jenkins-Variablen aus der Umgebung
my %info = (
    build_number => $ENV{BUILD_NUMBER} // die("BUILD_NUMBER fehlt\n"),
    workspace    => $ENV{WORKSPACE}    // die("WORKSPACE fehlt\n"),
    git_commit   => $ENV{GIT_COMMIT}   // die("GIT_COMMIT fehlt\n"),
    job_name     => $ENV{JOB_NAME}     // 'unbekannt',
);

my $dist = path($info{workspace}, 'dist');
$dist->mkpath;
$dist->child('build.json')->spew(JSON::PP->new->canonical->pretty->encode(\%info));
print "Build $info{build_number} fertig (Commit $info{git_commit})\n";
```

`ci/scripts/test.pl`:

```
use strict;
use warnings;
use Path::Tiny;
use JSON::PP;

my $file = path($ENV{WORKSPACE} // '.', 'dist', 'build.json');
die "dist/build.json fehlt (Artefakt aus dem Build-Job?)\n" unless $file->exists;

my $info = decode_json($file->slurp);
my $ok   = ($info->{build_number} && $info->{git_commit}) ? 1 : 0;

# JUnit-Report, den GitLab (und Jenkins) anzeigen koennen
my $failure  = $ok ? '' : '<failure message="build.json unvollstaendig"/>';
my $failures = $ok ? 0 : 1;
path('report.xml')->spew(<<"XML");
<testsuite name="perl" tests="1" failures="$failures">
  <testcase classname="build" name="build.json ist vollstaendig">$failure</testcase>
</testsuite>
XML

print $ok ? "Test ok\n" : "Test fehlgeschlagen\n";
exit($ok ? 0 : 1);
```

`ci/scripts/deploy.pl`:

```
use strict;
use warnings;
use Getopt::Long;

GetOptions('target=s' => \my $target) or die "Aufruf: deploy.pl --target <name>\n";
die "--target fehlt\n" unless $target;
print "Deploy von Build $ENV{BUILD_NUMBER} nach $target\n";
```

## Schritt 4: Die Pipeline

`.gitlab-ci.yml`:

```
stages:
  - image
  - build
  - test
  - deploy

variables:
  PERL_IMAGE: $CI_REGISTRY_IMAGE/perl-ci:1.0
  DEPLOY_TARGET: dev
  # Jenkins-Variablen nachbilden, damit die Perl-Skripte unveraendert laufen
  BUILD_NUMBER: $CI_PIPELINE_IID
  WORKSPACE: $CI_PROJECT_DIR
  JOB_NAME: $CI_JOB_NAME
  GIT_COMMIT: $CI_COMMIT_SHA

perl-image:
  stage: image
  image:
    name: gcr.io/kaniko-project/executor:debug
    entrypoint: [""]
  script:
    - echo "{\"auths\":{\"$CI_REGISTRY\":{\"auth\":\"$(printf '%s:%s' "$CI_REGISTRY_USER" "$CI_REGISTRY_PASSWORD" | base64 | tr -d '\n')\"}}}" > /kaniko/.docker/config.json
    - /kaniko/executor --context "$CI_PROJECT_DIR" --dockerfile ci/Dockerfile --destination "$PERL_IMAGE"
  rules:
    - changes: [ci/Dockerfile, ci/cpanfile]

.perl:
  image: $PERL_IMAGE

build:
  extends: .perl
  stage: build
  script:
    - perl ci/scripts/build.pl
  artifacts:
    paths: [dist/]
    expire_in: 1 week

test:
  extends: .perl
  stage: test
  script:
    - perl ci/scripts/test.pl
  artifacts:
    when: always
    reports:
      junit: report.xml

deploy:
  extends: .perl
  stage: deploy
  script:
    - perl ci/scripts/deploy.pl --target "$DEPLOY_TARGET"
  rules:
    - if: $CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH
```

Was hier passiert:

  * `perl-image` baut das Perl-Image mit Kaniko (wie in Block 7) und legt es in die Container Registry des Projekts. Der Job laeuft nur, wenn sich `ci/Dockerfile` oder `ci/cpanfile` aendern
  * `.perl` ist eine versteckte Vorlage (Name beginnt mit Punkt). Die Jobs uebernehmen sie mit `extends:` und nutzen so alle das Perl-Image
  * `variables:` bildet die Jenkins-Variablen auf GitLab-Variablen ab. Die Skripte merken nichts davon
  * `dist/` aus `build` kommt als Artefakt bei `test` an. Ohne `artifacts:` waere der Ordner dort nicht da
  * `report.xml` erscheint in der Pipeline im Tab **Tests**
  * `deploy` hat statt `when { branch 'main' }` eine Regel auf den Default-Branch

## Schritt 5: Ergebnis pruefen

Nach dem Commit auf `main` die Pipeline oeffnen (Build > Pipelines).

**Erwartet:** Alle vier Jobs `perl-image`, `build`, `test` und `deploy` sind gruen (so getestet).
Im Log stehen:

```
Build 1 fertig (Commit <Commit-Hash>)
Test ok
Deploy von Build 1 nach dev
```

Im Tab **Tests** der Pipeline steht ein Testfall `build.json ist vollstaendig` mit Status erfolgreich.

Beim naechsten Commit, der weder `ci/Dockerfile` noch `ci/cpanfile` aendert, wird `perl-image` uebersprungen. Die Jobs ziehen das fertige Image aus der Registry.

## Schritt 6: Den Fehlerfall ausprobieren

Typischer Fehler bei einer Migration: eine Jenkins-Variable wird nicht nachgebildet.

  1. Neuen Branch `fehler` anlegen
  1. In `.gitlab-ci.yml` die Zeile `GIT_COMMIT: $CI_COMMIT_SHA` loeschen und committen

**Erwartet:** `build` schlaegt fehl, `test` wird uebersprungen (skipped) und `deploy` laeuft auf dem Branch ohnehin nicht. Im Log von `build` steht (so getestet):

```
GIT_COMMIT fehlt
```

Das Skript meldet genau die Variable, die fehlt. Zeile wieder einfuegen, dann ist die Pipeline wieder gruen.

Hinweis: Auf einem neuen Branch laeuft `perl-image` einmal mit, weil GitLab dort nicht mit einem Vorgaenger vergleichen kann (`changes:` ist dort immer wahr). Das dauert etwas laenger, ist aber kein Fehler.

## Migration in Schritten (fuer das eigene Projekt)

  1. **Inventur:** Welche Skripte, welche CPAN-Module und welche Perl-Version? Welche Jenkins-Variablen lesen die Skripte? Rufen Skripte die Jenkins-API oder `jenkins-cli` auf? Das muss auf die GitLab-API umgestellt werden
  1. **Skripte ins Repo:** Skripte, die nur auf dem Jenkins-Server oder den Agents liegen, kommen unter Versionskontrolle
  1. **Image bauen:** `cpanfile` aus der Inventur, ein Dockerfile, ein Job zum Bauen
  1. **Stages 1:1 uebernehmen:** Zuerst jede Jenkins-Stage als Job, noch ohne Optimierung
  1. **Parallelbetrieb:** Beide Pipelines laufen auf demselben Commit, Ergebnisse und Artefakte vergleichen
  1. **Aufraeumen:** Gemeinsame Teile (`.perl`, Image-Bau) in ein Template-Projekt auslagern und per `include:` einbinden (Block 6). Pipeline-Steuerung in Skripten (z.B. "nur auf main") durch `rules:` ersetzen
  1. **Jenkins abschalten**, wenn die Ergebnisse stabil gleich sind

Parameter und Passwoerter:

  * Jenkins-Parameter werden `variables:` mit Standardwert. Beim manuellen Start (Run pipeline) lassen sie sich ueberschreiben
  * Jenkins-Credentials werden CI/CD-Variablen (Settings > CI/CD > Variables), Masked und bei Deploy-Secrets zusaetzlich Protected

## Zusammenfassung

| Thema | Loesung in GitLab CI |
|-------|----------------------|
| Perl und CPAN-Module | Image aus `cpanfile` und Dockerfile, in der Registry |
| Jenkins-Variablen | `variables:` mit gleichen Namen |
| Gemeinsame Basis | Versteckter Job `.perl` und `extends:` |
| Dateien zwischen Stages | `artifacts:` |
| JUnit-Report | `artifacts: reports: junit:` |
| Nur auf main deployen | `rules: if: $CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH` |
| Skripte | Bleiben unveraendert |

## Aufraeumen

Das Testprojekt kann bleiben oder unter Settings > General > Advanced > Delete project geloescht werden.
