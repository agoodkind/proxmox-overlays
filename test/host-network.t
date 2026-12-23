use strict;
use warnings;

use Cwd qw(getcwd);
use File::Temp qw(tempdir);
use File::Path qw(make_path);
use FindBin;
use JSON::PP ();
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

unlink("$etc/network/interfaces.new", "$etc/$uplink") == 2
    or die "Cannot remove bridge fixtures: $!\n";
my $static =
    "auto nic1\niface nic1 inet static\n"
    . "\taddress 192.0.2.10/24\n\tgateway 192.0.2.1\n"
    . "\taddress 2001:db8::10/64\n\taccept-ra 2\n\tautoconf 1\n"
    . "\niface nic2 inet manual\n\tmtu 1500\nsource /etc/network/interfaces.d/*\n";
my $interfaces = 'network/interfaces';
write_text($interfaces, $static);
my @activated;
my $port = PVE::HostNetwork->new(
    $etc,
    undef,
    sub {
        push @activated, $_[0];
        die "port activation failed\n" if @activated == 2;
    },
);
my $saved = {
    cidr => '192.0.2.10/24',
    cidr6 => '2001:db8::10/64',
    gateway => '192.0.2.1',
    autostart => 1,
};
is_deeply($port->read('ethernet', $node, 'nic1'), $saved, 'imports both addresses together');
$port->stage('ethernet', $node, 'nic1', $saved);
is_deeply(\@activated, [], 'import does not reload the port');
my $changed = { %$saved, cidr6 => '2001:db8::11/64', autostart => 0 };
$port->stage('ethernet', $node, 'nic1', $changed);
my $updated = $static;
$updated =~ s/^auto nic1\n//;
$updated =~ s/::10/::11/;
is($port->contents($interfaces), $updated, 'preserves router settings and other ports');
is_deeply(\@activated, ['nic1'], 'activates only the requested port');
eval { $port->stage('ethernet', $node, 'nic1', $saved); };
like($@, qr/activation failed/, 'reports failed activation');
is($port->contents($interfaces), $updated, 'restores the previous addresses');
is_deeply(\@activated, [qw(nic1 nic1 nic1)], 'reactivates the previous settings');

eval { $port->stage('ethernet', $node, 'nic3', $saved); };
like($@, qr/Missing Ethernet/, 'rejects an unconfigured port');
my $manual = { autostart => 0 };
my $unnumbered = $port->read('ethernet', $node, 'nic2');
is(JSON::PP::encode_json($unnumbered->{autostart}), '0', 'the API returns a numeric disabled flag');
is_deeply($unnumbered, $manual, 'imports an unnumbered port');
for my $settings (
    { cidr => '192.0.2.12/24', autostart => 1 },
    { cidr6 => '2001:db8::12/64', gateway6 => '2001:db8::1', autostart => 1 }, $manual,
) {
    $port->stage('ethernet', $node, 'nic2', $settings);
    is_deeply($port->read('ethernet', $node, 'nic2'), $settings, 'sets only requested addresses');
    is_deeply($port->read('ethernet', $node, 'nic1'), $changed, 'leaves the other port alone');
}
is($port->contents($interfaces), $updated, 'preserves the MTU when removing addresses');
eval { $port->stage('ethernet', $node, 'nic2', { %$manual, gateway => '192.0.2.1' }); };
like($@, qr/Invalid gateway/, 'a gateway requires an address of the same family');
for my $invalid (
    { cidr => '192.0.2.1/33' },
    { cidr6 => '192.0.2.1/24' },
    { gateway => "192.0.2.1\nup false" },
) {
    eval { $port->stage('ethernet', $node, 'nic1', { %$saved, %$invalid }); };
    like($@, qr/Invalid/, 'rejects malformed Ethernet values before writing');
}
write_text('network/interfaces.new', $static);
eval { $port->stage('ethernet', $node, 'nic1', $saved); };
like($@, qr/pending network/, 'leaves pending Proxmox changes alone');
is($port->contents($interfaces), $updated, 'rejected changes preserve the original file');

unlink("$etc/network/interfaces.new") or die "Cannot clear pending network edits: $!\n";
my $split =
    "auto nic1\niface nic1 inet static\n"
    . "\taddress 192.0.2.10/24\n\tgateway 192.0.2.1\n\tmtu 1500\n"
    . "\n# IPv6 settings\niface nic1 inet6 static\n"
    . "\taddress 2001:db8::10/64\n\taccept-ra 2\n\tautoconf 1\n"
    . "\nauto nic2\niface nic2 inet manual\nsource /etc/network/interfaces.d/*\n";
write_text($interfaces, $split);
@activated = ();
my $separate = $port->read('ethernet', $node, 'nic1');
is(JSON::PP::encode_json($separate->{autostart}), '1', 'the API returns a numeric autostart flag');
is_deeply($separate, $saved, 'imports the IPv4 and IPv6 blocks as one port');
$port->stage('ethernet', $node, 'nic1', $saved);
$port->stage('ethernet', $node, 'nic2', { autostart => 1 });
is_deeply(\@activated, [], 'unchanged static and manual ports stay up');
is($port->contents($interfaces), $split, 'an identical update preserves both blocks');

my $dual = { %$changed, cidr => '192.0.2.11/24', gateway6 => '2001:db8::1' };
$port->stage('ethernet', $node, 'nic1', $dual);
my $next = $split;
$next =~ s/^auto nic1\n//;
$next =~ s/192\.0\.2\.10/192.0.2.11/;
$next =~ s/inet6 static\n/inet6 static\n\tgateway 2001:db8::1\n/;
$next =~ s/::10/::11/;
is($port->contents($interfaces), $next, 'each address and gateway stays with its address family');
is_deeply($port->read('ethernet', $node, 'nic1'), $dual, 'reads both updated blocks');
is_deeply(\@activated, ['nic1'], 'both family updates activate one port once');
eval { $port->stage('ethernet', $node, 'nic1', $saved); };
like($@, qr/activation failed/, 'reports activation failure after editing both blocks');
is($port->contents($interfaces), $next, 'restores both blocks on activation failure');
is_deeply(\@activated, [qw(nic1 nic1 nic1)], 'reactivates only the selected port on rollback');

my $ipv4 = { autostart => 0, cidr => '192.0.2.11/24', gateway => '192.0.2.1' };
$port->stage('ethernet', $node, 'nic1', $ipv4);
like(
    $port->contents($interfaces),
    qr/iface nic1 inet6 manual\n\taccept-ra 2\n\tautoconf 1/,
    'removing the static IPv6 address preserves its settings',
);
is_deeply($port->read('ethernet', $node, 'nic1'), $ipv4, 'the IPv4 block remains active');
$port->stage('ethernet', $node, 'nic1', $saved);
is($port->contents($interfaces), $split, 'reinstates the IPv6 address under its original header');

for my $conflict (
    "iface nic1 inet manual\n",
    "iface nic1 inet6 static\n\taddress 2001:db8::11/64\n",
    "iface nic1 inet dhcp\n",
) {
    write_text($interfaces, $split . $conflict);
    eval { $port->stage('ethernet', $node, 'nic1', $manual); };
    like($@, qr/Ethernet stanza/, 'rejects duplicate or unsupported interface blocks');
    is($port->contents($interfaces), $split . $conflict, 'rejected edits leave the file intact');
}
my $mixed = $static . "iface nic1 inet6 manual\n";
write_text($interfaces, $mixed);
eval { $port->stage('ethernet', $node, 'nic1', $manual); };
like($@, qr/address family/, 'rejects a combined block next to a separate IPv6 block');
done_testing();
