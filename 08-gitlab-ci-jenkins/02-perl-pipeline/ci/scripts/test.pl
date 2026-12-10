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
