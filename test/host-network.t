use strict;
use warnings;

use Cwd qw(getcwd);
use File::Temp qw(tempdir);
use File::Path qw(make_path);
use FindBin;
use Test::More;

my $root = tempdir(CLEANUP => 1);
my $cwd = getcwd();
chdir($root) or die "Cannot enter $root: $!\n";
my $patch = "$FindBin::Bin/../patches/pve-manager-50-host-network.patch";
system('git', 'apply', '--include=PVE/HostNetwork.pm', $patch) == 0
    or die "Cannot extract the host network module from $patch\n";
chdir($cwd) or die "Cannot return to $cwd: $!\n";
require "$root/PVE/HostNetwork.pm";

my $etc = "$root/etc";
make_path("$etc/network/interfaces.d");
my $invalid;
my $network = PVE::HostNetwork->new($etc, sub { die "invalid rules\n" if $invalid; });
my $node = 'host-a';
my $main = "iface nic1 inet manual\nsource /etc/network/interfaces.d/*\n";
my $sdn = "auto vmnet\niface vmnet\n\tbridge_ports none\n";
my $uplink = 'network/interfaces.d/host-a-uplink';
my $subnet = 'network/interfaces.d/sdn';
my $dhcp = 'dhcp/dhclient.conf';
my $policy = 'network/ifupdown2/policy.d/dhcp.json';
my $stop = 'systemd/system/nftables.service.d/guest-nat.conf';

sub write_text {
    my ($file, $data) = @_;
    open(my $fh, '>', "$etc/$file") or die "Cannot open $file: $!\n";
    print {$fh} $data;
    close($fh) or die "Cannot close $file: $!\n";
}

write_text('network/interfaces', $main);
write_text($subnet, $sdn);
my $bridge =
    { port => 'nic1', autostart => 1, dhcp4 => 1, slaac => 1, stp => 0, forward_delay => 0 };
is($network->read('bridge', $node, 'vmbr0'), undef, 'a new host lacks a managed uplink');
$network->stage('bridge', $node, 'vmbr0', $bridge);
is_deeply($network->read('bridge', $node, 'vmbr0'), $bridge, 'reads configured bridge settings');
my $text = $network->contents($uplink);
like($text, qr/accept-ra 2\n\tautoconf 1/, 'a forwarding bridge accepts router advertisements');
write_text($uplink, "# Existing uplink\n\n$text");
$network->stage('bridge', $node, 'vmbr0', $bridge);
is(
    $network->contents($uplink),
    "# Existing uplink\n\n$text",
    'a repeat apply preserves imported content',
);
$network->stage('bridge', $node, 'vmbr0', { %$bridge, slaac => 0, dhcp4 => 0 });
like($network->contents($uplink), qr/iface vmbr0 inet manual/, 'manual addressing disables DHCP');
is($network->read('bridge', $node, 'vmbr0')->{slaac}, 0, 'disabling SLAAC survives a refresh');
is($network->contents('network/interfaces'), $main, 'preserves Proxmox interfaces');
is($network->contents($subnet), $sdn, 'preserves the generated SDN file');
write_text('network/interfaces', "iface nic1 inet manual\n");
eval { $network->read('bridge', $node, 'vmbr0'); };
like($@, qr/Include/, 'a detached uplink file cannot be imported');
write_text('network/interfaces', $main);
write_text('network/interfaces.new', "$main\niface vmbr0 inet static\n");
eval { $network->read('bridge', $node, 'vmbr0'); };
like($@, qr/already belongs/, 'rejects conflicting imports');
eval { $network->stage('bridge', $node, 'vmbr0', $bridge); };
like($@, qr/already belongs/, 'rejects a duplicate bridge in pending Proxmox settings');
write_text('network/interfaces.new', $main);
eval { $network->stage('bridge', $node, 'vmbr0', { %$bridge, port => "nic1\nup id" }); };
like($@, qr/Invalid bridge port/, 'rejects extra interface directives');

my $options = { wait => 0, use_dns => 0 };
$network->stage('dhcp', $node, undef, $options);
unlike($network->contents($dhcp), qr/domain-name-servers/, 'the DHCP client omits DNS options');
my $existing = $network->contents($dhcp);
$existing =~ s/, interface-mtu/,\n\tinterface-mtu/;
write_text($dhcp, "# Existing DHCP settings\n\n$existing");
write_text($policy, '{"dhcp":{"defaults":{"dhcp-wait":"no","other":"keep"}}}');
is_deeply($network->read('dhcp', $node), $options, 'imports a multiline request');
{

    package FailedWrite;
    our @ISA = ('PVE::HostNetwork');

    sub install {
        my ($self, $path, $data) = @_;
        die "write failed\n" if $path eq $policy;
        return $self->SUPER::install($path, $data);
    }
}
{
    my $failure = FailedWrite->new($etc);
    eval { $failure->stage('dhcp', $node, undef, { wait => 1, use_dns => 1 }); };
    like($@, qr/write failed/, 'returns an error when the second file fails');
    is(
        $network->contents($dhcp),
        "# Existing DHCP settings\n\n$existing",
        'restores the original client file',
    );
}
$network->stage('dhcp', $node, undef, { wait => 1, use_dns => 1 });
like($network->contents($policy), qr/"other"\s*:\s*"keep"/, 'retains other policy settings');
like($network->contents($dhcp), qr/domain-name-servers/, 'requests DNS when enabled');

my $nat = {
    table_name => 'guest_nat',
    interface => 'vmbr0',
    ipv4_cidr => '10.240.0.0/16',
    ipv6_cidr => '2001:db8:1:100::/56',
    conntrack_zone => 1,
};
$network->stage('masquerade', $node, undef, $nat);
is_deeply($network->read('masquerade', $node), $nat, 'imports both address families and the zone');
like(
    $network->contents($stop),
    qr/delete table inet guest_nat/,
    'stop removes only the managed table',
);
my $rules = $network->contents('nftables.conf');
$invalid = 1;
eval { $network->stage('masquerade', $node, undef, { %$nat, conntrack_zone => 2 }); };
like($@, qr/invalid rules/, 'propagates the nft validation error');
is($network->contents('nftables.conf'), $rules, 'validation precedes publication');
eval { $network->stage('masquerade', $node, undef, { %$nat, ipv6_cidr => '2001:db8::1/64' }); };
like($@, qr/network address/, 'rejects prefixes with host bits');
write_text('nftables.conf', $rules . "table inet unrelated {}\n");
eval { $network->stage('masquerade', $node, undef, $nat); };
like($@, qr/Unsupported rules/, 'refuses to overwrite unrelated firewall rules');
done_testing();
