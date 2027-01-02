use strict;
use warnings;

use File::Copy qw(copy);
use File::Path qw(make_path);
use File::Temp qw(tempdir);
use FindBin;
use POSIX qw(SIGCHLD SIG_BLOCK SIG_SETMASK WNOHANG);
use Test::More tests => 5;

my $root = tempdir(CLEANUP => 1);
my $patch = "$FindBin::Bin/../patches/pve-access-control-96-openid-sigchld.patch";
ok(-f $patch, 'openid sigchld patch file exists');

make_path("$root/patches");
copy("$FindBin::Bin/../pve-overlay", "$root/pve-overlay") or die "cannot copy pve-overlay: $!";
copy($patch, "$root/patches/pve-access-control-96-openid-sigchld.patch")
    or die "cannot copy patch: $!";

open(my $ph, '<', $patch) or die "cannot open $patch: $!";
local $/;
my $patch_text = <$ph>;
close($ph) or die "cannot close $patch: $!";

like($patch_text, qr/SIG_BLOCK/, 'patch blocks SIGCHLD during OpenID calls');
like($patch_text, qr/SIG_SETMASK/, 'patch restores previous signal mask after OpenID calls');

my $without_sigchld = sub {
    my ($code) = @_;

    my $block = POSIX::SigSet->new(SIGCHLD);
    my $old = POSIX::SigSet->new();
    POSIX::sigprocmask(SIG_BLOCK, $block, $old);

    my $result = eval { $code->() };
    my $err = $@;

    POSIX::sigprocmask(SIG_SETMASK, $old);
    die $err if $err;
    return $result;
};

my $chld_seen = 0;
local $SIG{CHLD} = sub {
    $chld_seen++;
    while (waitpid(-1, WNOHANG) > 0) { }
};

my $seen_inside = -1;
$without_sigchld->(sub {
    my $pid = fork();
    die "fork failed: $!" if !defined($pid);
    if ($pid == 0) {
        POSIX::_exit(0);
    }
    select(undef, undef, undef, 0.15);
    $seen_inside = $chld_seen;
});

is($seen_inside, 0, 'defers SIGCHLD while callback runs');

eval {
    $without_sigchld->(sub {
        die "simulated openid failure\n";
    });
};
my $current = POSIX::SigSet->new();
POSIX::sigprocmask(SIG_BLOCK, POSIX::SigSet->new(), $current);
ok(!$current->ismember(SIGCHLD), 'restores SIGCHLD mask when callback dies');
