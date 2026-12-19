# Proxmox VE permission overlays

This repository patches Proxmox VE Perl modules to add narrow privileges that stock Proxmox restricts to `root@pam`. Scoped API tokens can then manage individual guests, host settings, and ACME accounts without root access. Read the [permission reference](docs/permissions.md) for each privilege, ACL path, and API method.

## How overlays apply

`pve-overlay` reads packaged Perl modules from `/usr/share/perl5`. It writes patched copies into `/etc/perl` without modifying packaged files. Debian Perl searches `/etc/perl` before `/usr/share/perl5`, so Proxmox services load the patched modules automatically.

An APT pre-install hook tests every patch against incoming package upgrades, blocks conflicting upgrades, and emails root. A dpkg post-install hook rebuilds overlays after package updates or deletes incompatible copies when a direct `dpkg` command bypasses APT.

## Apply on a node

Run these commands as `root` from a copy of this repository on the node. Run `./pve-overlay apply` again after moving the repository because the dpkg hook invokes the script from its installed path.

1. Run `./pve-overlay check` to verify that every patch applies cleanly to the installed packages.
2. Run `./pve-overlay apply` to write patched modules, install APT and dpkg hooks, and restart Proxmox services.
3. Run `./pve-overlay status` and verify that every line reports `current`.

Run `./pve-overlay remove` to return to packaged modules. Packaged `qemu-server` deletes the `vsock` option from a VM configuration when it rewrites that file.

## Create a scoped token

This example grants one API token permission to change `nesting` on container 101.

1. Create a role: `pveum role add CtNesting --privs "VM.Config.Nesting VM.Audit"`.
2. Create a user: `pveum user add svc-nesting@pve`.
3. Create a privilege-separated token: `pveum user token add svc-nesting@pve deploy --privsep 1`. Proxmox prints the secret once.
4. Grant the role to the user: `pveum acl modify /vms/101 --users svc-nesting@pve --roles CtNesting`.
5. Grant the role to the token: `pveum acl modify /vms/101 --tokens 'svc-nesting@pve!deploy' --roles CtNesting`.

Proxmox requires both ACL grants. This token cannot change another option or another guest.

## Development

Install `Perl::Tidy` with `brew install perltidy` on macOS. On Linux, install it with `cpan Perl::Tidy`. Run `make test` for the local test suite and `make tidy-check` to verify Perl formatting.

Pull requests and daily CI runs check that every patch applies and loads against current Proxmox VE stable and test packages. Pushing to `main` publishes a versioned GitHub Release automatically.

[.perltidyrc](.perltidyrc) copies the [Proxmox formatter profile](https://git.proxmox.com/?p=proxmox-perltidy.git;a=blob;f=src/perltidyrc;hb=ba5df00add5bfd70245ae1cbd8eb9d9f55c723f4). Copyright 2025 Thomas Lamprecht, Proxmox Support Team <support@proxmox.com>. [GNU General Public License version 3 or later](LICENSES/GPL-3.0-or-later.txt) applies to that profile.
