use strict;
use warnings;
use Getopt::Long;

GetOptions('target=s' => \my $target) or die "Aufruf: deploy.pl --target <name>\n";
die "--target fehlt\n" unless $target;
print "Deploy von Build $ENV{BUILD_NUMBER} nach $target\n";
