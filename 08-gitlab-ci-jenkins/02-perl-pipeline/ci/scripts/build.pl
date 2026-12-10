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
