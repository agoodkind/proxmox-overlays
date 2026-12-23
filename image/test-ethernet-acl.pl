#!/usr/bin/env perl
# Test per-port Ethernet permissions against installed Proxmox API methods.
use strict;
use warnings;

use File::Temp qw(tempdir);
use Test::More;

my $overlay = shift // die "Specify the pve-overlay script.\n";
my $root = tempdir(CLEANUP => 1);
my $lib = "$root/etc/perl";
system($overlay, 'apply', '--no-system', '--host-root', $root, '--target-dir', $lib) == 0
    or die "Cannot prepare isolated Proxmox modules.\n";
unshift @INC, $lib;
require PVE::API2::Nodes;
require PVE::RPCEnvironment;

my $rpc = PVE::RPCEnvironment->init('cli');
my $config = <<'CONFIG';
user:reader@pve:1:0::::::
user:writer@pve:1:0::::::
user:dns@pve:1:0::::::
role:EthernetRead:Sys.Ethernet.Audit:
role:EthernetWrite:Sys.Ethernet.Audit,Sys.Ethernet.Modify:
role:DNS:Sys.DNS.Audit,Sys.DNS.Modify:
acl:0:/nodes/host-a/network/eno1:reader@pve:EthernetRead:
acl:0:/nodes/host-a/network/eno1:writer@pve:EthernetWrite:
acl:0:/nodes/host-a:dns@pve:DNS:
CONFIG
$rpc->{user_cfg} = PVE::AccessControl::parse_user_config('user.cfg', $config);

sub allowed {
    my ($user, $api, $method, $node, $name) = @_;
    my $info = "PVE::API2::$api"->map_method_by_name($method);
    my $param = { node => $node, name => $name };
    my $ok = eval { $rpc->check_api2_permissions($info->{permissions}, "$user\@pve", $param); };
    die $@ if $@ && $@ !~ /permission check failed/i;
    return $ok;
}

ok(PVE::AccessControl::check_path('/nodes/host-a/network/lan-0'), 'accepts a port path');
ok(!PVE::AccessControl::check_path('/nodes/host-a/network/eno1/extra'), 'rejects extra segments');
ok(allowed('reader', 'HostNetwork', 'get_host_ethernet', 'host-a', 'eno1'), 'reader can import');
ok(!allowed('reader', 'HostNetwork', 'set_host_ethernet', 'host-a', 'eno1'), 'read only');
for my $method (qw(get_host_ethernet set_host_ethernet)) {
    ok(allowed('writer', 'HostNetwork', $method, 'host-a', 'eno1'), "$method on selected port");
    ok(!allowed('writer', 'HostNetwork', $method, 'host-a', 'eno2'),
        "$method on other port denied");
    ok(!allowed('writer', 'HostNetwork', $method, 'host-b', 'eno1'),
        "$method on other node denied");
    ok(!allowed('dns', 'HostNetwork', $method, 'host-a', 'eno1'), "DNS cannot use $method");
}
for my $method (qw(dns update_dns)) {
    ok(allowed('dns', 'Nodes::Nodeinfo', $method, 'host-a'), "DNS can use $method");
    ok(!allowed('writer', 'Nodes::Nodeinfo', $method, 'host-a'), "Ethernet cannot use $method");
}
ok(!allowed('writer', 'Network', 'reload_network_config', 'host-a'), 'cannot reload all ports');
ok(!allowed('writer', 'HostNetwork', 'set_host_bridge', 'host-a', 'eno1'), 'cannot change bridges');
done_testing();
