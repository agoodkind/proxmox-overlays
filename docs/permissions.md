# Permission reference

## Privileges

Every privilege below belongs to the `root` privilege group. Custom roles can list them. Among the built-in roles, only `Administrator` includes them.

| Privilege | ACL path | Operation |
| --- | --- | --- |
| `VM.Config.Nesting` | `/vms/<vmid>` | Change the `nesting` flag in the `features` option of a container |
| `VM.Config.Keyctl` | `/vms/<vmid>` | Change the `keyctl` flag in the `features` option of a container |
| `VM.Config.Vsock` | `/vms/<vmid>` | Set, delete, or revert the `vsock` option of a VM |
| `VM.Config.BPFDelegate.Cmd.<Name>` | `/vms/<vmid>` | Add or remove one BPF command in the `bpfdelegate` option of an unprivileged container |
| `VM.Config.BPFDelegate.Map.<Name>` | `/vms/<vmid>` | Add or remove one BPF map type in the `bpfdelegate` option of an unprivileged container |
| `VM.Config.BPFDelegate.Prog.<Name>` | `/vms/<vmid>` | Add or remove one BPF program type in the `bpfdelegate` option of an unprivileged container |
| `VM.Config.BPFDelegate.Attach.<Name>` | `/vms/<vmid>` | Add or remove one BPF attach type in the `bpfdelegate` option of an unprivileged container |
| `VM.Config.HostNIC` | `/vms/<vmid>` | Change a container's host interface options |
| `Sys.HostNIC.Use` | `/hostnic/<ifname>` | Use a host interface in a container |
| `VM.Guest.Exec` | `/vms/<vmid>` | Run a command as root in a running container or through the QEMU guest agent in a running VM |
| `VM.Guest.FileRead` | `/vms/<vmid>` | Read a file as root in a running container or through the QEMU guest agent in a running VM |
| `VM.Guest.FileWrite` | `/vms/<vmid>` | Write a file as root in a running container or through the QEMU guest agent in a running VM |
| `Sys.ACME.Account.Audit` | `/acme/accounts/<name>` | Read one ACME account and see it in the account list |
| `Sys.ACME.Account.Create` | `/acme/accounts/<name>` | Register an ACME account with that name |
| `Sys.ACME.Account.Modify` | `/acme/accounts/<name>` | Update or refresh one ACME account |
| `Sys.ACME.Account.Remove` | `/acme/accounts/<name>` | Deactivate and delete one ACME account |
| `Sys.ACME.Plugin.Audit` | `/acme/plugins/<id>` | Read one plugin without its credentials and see it in the plugin list |
| `Sys.ACME.Plugin.Secret.Audit` | `/acme/plugins/<id>` | Read the `data` option of one plugin, which stores the DNS API credentials |
| `Sys.ACME.Plugin.Create` | `/acme/plugins/<id>` | Add a plugin with that id |
| `Sys.ACME.Plugin.Modify` | `/acme/plugins/<id>` | Change every plugin option except `data` |
| `Sys.ACME.Plugin.Secret.Modify` | `/acme/plugins/<id>` | Set, replace, or delete the `data` option of one plugin |
| `Sys.ACME.Plugin.Remove` | `/acme/plugins/<id>` | Delete one plugin |
| `Sys.ACME.Certificate.Order` | `/nodes/<node>` | Order a node certificate |
| `Sys.ACME.Certificate.Renew` | `/nodes/<node>` | Renew the node certificate |
| `Sys.ACME.Certificate.Revoke` | `/nodes/<node>` | Revoke the node certificate |
| `Sys.ACME.Config.Audit` | `/nodes/<node>` | Read the `acme` and `acmedomain<n>` options of the node config |
| `Sys.ACME.Config.Account.Modify` | `/nodes/<node>` | Set or delete the `acme` option of the node config |
| `Sys.ACME.Config.Domain.Modify` | `/nodes/<node>` | Set an `acmedomain<n>` option of the node config |
| `Sys.ACME.Config.Domain.Remove` | `/nodes/<node>` | Delete an `acmedomain<n>` option of the node config |
| `Sys.KernelModules.Audit` | `/nodes/<node>` | Read the node's persistent kernel module list and loaded status |
| `Sys.KernelModules.Modify` | `/nodes/<node>` | Set the node's persistent kernel module list and load its allowlisted modules |
| `Sys.HostNetwork.Audit` | `/nodes/<node>` | Read saved host network settings with `GET` |
| `Sys.HostNetwork.Modify` | `/nodes/<node>` | Save host network settings with `PUT` |
| `Sys.Ethernet.Audit` | `/nodes/<node>/network/<name>` | Read one physical Ethernet port |
| `Sys.Ethernet.Modify` | `/nodes/<node>/network/<name>` | Configure one physical Ethernet port |
| `Sys.DNS.Audit` | `/nodes/<node>` | Read the node’s DNS settings |
| `Sys.DNS.Modify` | `/nodes/<node>` | Update the node’s DNS settings |
| `Sys.SRIOV.Audit` | `/nodes/<node>` | Read the desired configuration and current VF PCI addresses, MACs, drivers, and Linux names with `GET /nodes/<node>/sriov/<ifname>` |
| `Sys.SRIOV.Modify` | `/nodes/<node>` | Apply and save an SR-IOV declaration with `PUT` or disable the managed VFs and remove the declaration with `DELETE` on the same path |
| `Sys.HostArtifacts.Audit` | `/nodes/<node>` | Read the installed record and the live file state of a host artifact target on the node |
| `Sys.HostArtifacts.Modify` | `/nodes/<node>` | Stage and install a host artifact on the node |
| `Sys.HostSecrets.Modify` | `/nodes/<node>` | Set a secret field of a host artifact target on the node |

## ACL paths

| Path | Scope |
| --- | --- |
| `/acme` | Every ACME account and plugin, with propagation |
| `/acme/accounts` | Every ACME account, with propagation |
| `/acme/accounts/<name>` | One ACME account |
| `/acme/plugins` | Every ACME plugin, with propagation |
| `/acme/plugins/<id>` | One ACME plugin |
| `/hostnic` | Every host interface |
| `/hostnic/<ifname>` | One host interface |
| `/nodes/<node>/network/<name>` | One Ethernet port on one node |

An account name or plugin id starts with a letter and continues with one or more letters, digits, `_`, or `-`. The access control module rejects every other path under `/acme`.

## ACME plugins, certificates, and node options

`Sys.Modify` authorizes plugin and node-option operations on `/` and certificate operations on `/nodes/<node>/certificates`. `Sys.Audit` on `/` reads the whole node configuration.

A plugin request needs one privilege for each kind of change. A `POST` or `PUT` that sets `data` needs `Sys.ACME.Plugin.Secret.Modify` in addition to `Create` or `Modify`. A `PUT` that changes only `data` needs only `Sys.ACME.Plugin.Secret.Modify`.

A node config request from a user without `Sys.Modify` on `/` may change only `acme` and `acmedomain<n>` options. One other option in the request fails the whole request.

## Container feature flags

`PUT /nodes/{node}/lxc/{vmid}/config` accepts a caller with any `VM.Config` privilege on `/vms/{vmid}`, including `VM.Config.Nesting` and `VM.Config.Keyctl`. Each option then has its own check.

The `features` check compares the stored flags with the requested flags. A missing boolean flag equals `0`. `delete=features` counts as a change of every stored flag.

| Changed flag | Privileged container | Unprivileged container |
| --- | --- | --- |
| `nesting` | `VM.Config.Nesting` | `VM.Config.Nesting` or `VM.Allocate` |
| `keyctl` | `VM.Config.Keyctl` | `VM.Config.Keyctl` |
| Any other flag | `root@pam` only | `root@pam` only |

A request that changes several flags needs the privilege for each changed flag. A flag that keeps its value needs no privilege.

Container creation and restore use the same `features` check with no stored flags. A privileged container still requires `Sys.Modify` on `/` at creation and restore.

## Container BPF delegation

The `bpfdelegate` option applies to unprivileged containers. Each of `cmds`, `maps`, `progs`, and `attachs` accepts names separated by semicolons.

At container startup, the generated `lxc.hook.start-host` hook mounts bpffs at `/sys/fs/bpf` inside the container. The hook converts the configured lists to `delegate_cmds`, `delegate_maps`, `delegate_progs`, and `delegate_attachs` mount options. Proxmox rejects a directly configured `lxc.hook.start-host` entry.

```
bpfdelegate: cmds=prog_load;map_create;btf_load,maps=hash,progs=sched_cls;socket_filter,attachs=tcx_ingress;tcx_egress;cgroup_inet_ingress
```

Use the lowercase Linux v7.0 enum constant without its prefix. Remove `BPF_` from command and attach constants, `BPF_MAP_TYPE_` from map constants, and `BPF_PROG_TYPE_` from program constants. The option rejects `any`, numeric values, `unspec`, duplicate entries, entries from another list, and enum aliases.

| Key | Privilege | Example |
| --- | --- | --- |
| `cmds` | `VM.Config.BPFDelegate.Cmd.<Name>` | `prog_load` needs `VM.Config.BPFDelegate.Cmd.ProgLoad` |
| `maps` | `VM.Config.BPFDelegate.Map.<Name>` | `hash` needs `VM.Config.BPFDelegate.Map.Hash` |
| `progs` | `VM.Config.BPFDelegate.Prog.<Name>` | `sched_cls` needs `VM.Config.BPFDelegate.Prog.SchedCls` |
| `attachs` | `VM.Config.BPFDelegate.Attach.<Name>` | `tcx_ingress` needs `VM.Config.BPFDelegate.Attach.TcxIngress` |

Construct each privilege suffix by converting the option value from snake_case to CamelCase. The container API requires the corresponding privilege for each name added to or removed from `bpfdelegate`. It does not require privileges for unchanged names.

Proxmox rejects `bpfdelegate` for privileged containers. Container startup also rejects a privileged container that already has this option configured.

`PUT /nodes/{node}/lxc/{vmid}/config` accepts a caller with any of these privileges on `/vms/{vmid}`. The patched `PVE::AccessControl` defines the names, and the patched `PVE::LXC::Config` and the API privilege list read the names from it. The container patch depends on the access control patch.

The hook selects the `lxc-pve-overlay-mount` AppArmor profile before calling `move_mount`. `pve-overlay` installs the profile at `/etc/apparmor.d/lxc-pve-overlay-mount`.

## Container guest methods

Each method runs in `pvedaemon` as root on the node that hosts the container. The container must be running. A stopped container returns an error with its VM ID.

| Method | Path | Requirement |
| --- | --- | --- |
| `POST` | `/nodes/{node}/lxc/{vmid}/exec` | `VM.Guest.Exec` on `/vms/{vmid}` |
| `GET` | `/nodes/{node}/lxc/{vmid}/exec-status` | `VM.Guest.Exec` on `/vms/{vmid}` |
| `POST` | `/nodes/{node}/lxc/{vmid}/file-write` | `VM.Guest.FileWrite` on `/vms/{vmid}` |
| `GET` | `/nodes/{node}/lxc/{vmid}/file-read` | `VM.Guest.FileRead` on `/vms/{vmid}` |

`VM.Guest.Exec` runs any program as root in the container and can read or write any file there. `VM.GuestAgent.*` privileges do not authorize these methods.

`exec` returns `pid` at once and runs the command in a task worker that `pvedaemon` detaches with `fork_worker`. The worker survives the end of the `pvedaemon` process that started it and appears in the task list as `lxcexec`. `pid` is a random number, not a process ID, because a process ID can repeat before a caller reads the result.

The worker starts the command with `lxc-attach --clear-env`, the program that `pct exec` starts. `timeout` defaults to 120 seconds and accepts 1 to 3600. `lxc-attach` starts as the leader of a new process group. After the timeout the worker sends `TERM` to that group, then `KILL` after 5 seconds. A command that calls `setsid` leaves the group and keeps running. The `lxcexec` task of a timed-out command ends with the error `command timed out after <n> seconds` after the worker stores the result.

`exec-status` returns `exited: 0` while the command runs. After the command exits, it returns `exited: 1`, `exitcode`, base64 `out-data` and `err-data`, and `out-truncated` or `err-truncated` when an output exceeds 1 MiB, then deletes the stored result. A command that a signal ends returns 128 plus the signal number. A command that exceeded its timeout returns `exitcode` 124 and `timed-out`. A `pid` that is unknown, already read, or started for another container returns an error.

The worker stores the result in `/run/pve/lxc-exec/<vmid>/<pid>`, which only `root` can read (mode 0700). Each `exec` and `exec-status` call, for any container, deletes results that no caller read within one hour. It also deletes a directory without a status file after two hours.

`file-write` writes the decoded `content` to the absolute path `file` with `tee` in the container and replaces an existing file. `file-read` reads the file with `head` and returns base64 `content`. It sets `truncated` when the file exceeds 4 MiB.

`input-data` and `content` accept at most 128 KiB of base64, which is 96 KiB of data. `pve-http-server` rejects a request body above 512 KiB, and form encoding expands a base64 value to at most three times its length.

## VM guest methods

Command execution and file operations use the QEMU guest agent in a running VM. `exec` checks agent availability before starting its worker.

| Method | Path | Requirement |
| --- | --- | --- |
| `POST` | `/nodes/{node}/qemu/{vmid}/exec` | `VM.Guest.Exec` on `/vms/{vmid}` |
| `GET` | `/nodes/{node}/qemu/{vmid}/exec-status` | `VM.Guest.Exec` on `/vms/{vmid}` |
| `POST` | `/nodes/{node}/qemu/{vmid}/file-write` | `VM.Guest.FileWrite` on `/vms/{vmid}` |
| `GET` | `/nodes/{node}/qemu/{vmid}/file-read` | `VM.Guest.FileRead` on `/vms/{vmid}` |

`exec` returns a random `pid`, not a process ID, immediately and starts a `qmexec` task worker through `fork_worker`. `command` lists the program and arguments; base64 `input-data` supplies standard input.

`timeout` defaults to 120 seconds and accepts 1 to 3600. On timeout, the worker runs `kill` through the agent to send `TERM` to the guest process, then `KILL` after 5 seconds if needed. Child processes continue with qemu-ga 10.0. The task reports `command timed out after <n> seconds` after storing the result.

The `qmexec` worker retries the same `guest-exec` or `guest-exec-status` call at intervals of 0.05 to 1 second while the guest filesystems are frozen during a snapshot or backup; the command timeout counts from worker startup and includes this wait; an already started command continues without restarting while `exec-status` returns `exited: 0`. `exec-status` returns `exitcode` 124 with `timed-out` and empty output for a started command when the agent rejects calls until the timeout; the worker cannot run `kill` through the disabled agent to stop a guest process that is still running; `exec-status` returns an error with the agent message if the command never started.

`exec-status` returns `exited: 0` until the result is ready. A successful completed read returns `exited: 1`, `exitcode`, base64 `out-data` and `err-data`, and `out-truncated` or `err-truncated` for output exceeding 1 MiB. The read deletes the result. Signals produce 128 plus the signal number; timeouts produce `exitcode` 124 and `timed-out`. A `pid` without a stored result for the requested VM returns an error.

The worker stores results in `/run/pve/qemu-exec/<vmid>/<pid>` with directory mode 0700. Each `exec` and `exec-status` call deletes unread results after one hour and directories without a status file after two hours.

`file` must be an absolute path without NUL bytes and at most 4096 characters. `file-write` replaces the file through the agent. `file-read` returns base64 `content` and sets `truncated` above 4 MiB. Both methods call `file-close` after file operations. `input-data` and `content` accept at most 128 KiB of base64, or 96 KiB of data.

## VM vsock option

`vsock` is a boolean VM option with default `0`. With `vsock: 1`, the QEMU command has `-device vhost-vsock-pci,id=vsock0,guest-cid=<vmid>,bus=pci.1,addr=0x1f`.

| Operation | Requirement |
| --- | --- |
| Set, delete, or revert `vsock` through `POST` or `PUT /nodes/{node}/qemu/{vmid}/config` | `VM.Config.Vsock` on `/vms/{vmid}` |
| Create or restore a VM with `vsock` | `VM.Config.Vsock` on `/vms/{vmid}` in addition to the stock creation privileges |
| Clone a VM with `vsock: 1` | Stock clone privileges. The clone copies the option. |
| Set `args` | `root@pam` only, unchanged |

`VM.Config.Options` and `VM.Config.HWType` do not authorize a `vsock` change. A change on a running VM stays pending until the next cold start.

## ACME account methods

| Method | Path | Requirement |
| --- | --- | --- |
| `GET` | `/cluster/acme/account` | Any authenticated user. The result lists only accounts where the caller has `Sys.ACME.Account.Audit`. |
| `POST` | `/cluster/acme/account` | `Sys.ACME.Account.Create` on `/acme/accounts/<name>`. A request without `name` uses `default`. |
| `GET` | `/cluster/acme/account/{name}` | `Sys.ACME.Account.Audit` on `/acme/accounts/{name}` |
| `PUT` | `/cluster/acme/account/{name}` | `Sys.ACME.Account.Modify` on `/acme/accounts/{name}` |
| `DELETE` | `/cluster/acme/account/{name}` | `Sys.ACME.Account.Remove` on `/acme/accounts/{name}` |

`root@pam` passes every check. An account privilege grants no plugin, certificate, or node option operation.

## Kernel module methods

| Method | Path | Requirement |
| --- | --- | --- |
| `GET` | `/nodes/{node}/kernel-modules` | `Sys.KernelModules.Audit` on `/nodes/{node}` |
| `PUT` | `/nodes/{node}/kernel-modules` | `Sys.KernelModules.Modify` on `/nodes/{node}` |

`GET` runs in `pveproxy`. The `modules` field returns names from `/etc/modules-load.d/pve-overlay.conf` in file order. The `loaded` field contains one flag per name. Each flag is `1` when `/sys/module/<name>` exists and `0` otherwise.

The OpenTofu overlay module in `agoodkind/configs` writes each host's `/etc/pve-overlay/kernel-modules.allow` with one name per line. A missing allowlist file permits no names. The API cannot change the allowlist.

`PUT` runs as root in `pvedaemon`. The method accepts a `modules` array, including an empty array. Each name must satisfy all these conditions:

- The name matches `^[a-z0-9_]+$`.
- The allowlist includes the name.
- `modinfo -n` succeeds for the running kernel.
- `modinfo -n` does not print `(builtin)`.

`PUT` rejects the whole request before writing if any condition fails. The error identifies the name and failed condition.

`PUT` removes duplicate names, then runs `/sbin/modprobe -- <name>` for each accepted name in request order. `PUT` writes the accepted names to the persistent module file, one per line, only after every command exits 0. A `modprobe` failure stops the request with an error containing the module name and standard error. The persistent file retains its pre-request content. Modules loaded before the failure remain loaded. A successful request returns the `GET` result. `PUT` never unloads a module. A failed `modinfo -n` check rejects the request with the existing condition message plus any nonempty standard error.

At boot, `systemd-modules-load.service` reads `/etc/modules-load.d` before `pve-guests.service` starts guests.

## Host network methods

Each host network endpoint uses the base path `/nodes/{node}/host-network`. A `GET` request returns the saved settings or `null` if the node lacks a configuration for that endpoint.

A `PUT` request replaces the settings for the selected endpoint. The node stages bridge, DHCP and masquerade changes. Ethernet changes take effect immediately.

| Endpoint | Required fields | When changes take effect |
| --- | --- | --- |
| `ethernet/{name}` | `autostart` | The node runs `ifup` on the selected port when its settings change. |
| `bridges/{name}` | `port`, `autostart`, `dhcp4`, `slaac`, `stp`, `forward_delay` | The node reloads its network configuration. |
| `dhcp` | `wait`, `use_dns` | The node starts the DHCP client. |
| `masquerade` | `interface`, `table_name`, `ipv4_cidr`, `ipv6_cidr`, `conntrack_zone` | The firewall service loads the new rules. |

### Ethernet ports

Grant Ethernet privileges at the port path. For example, `/nodes/host-a/network/eno1` selects only port `eno1` on `host-a`. The node checks DNS permissions separately.

Import a standalone physical port with one combined block or separate `inet` and `inet6` blocks. Each block must use `static` or `manual`. The overlay rejects duplicate blocks for a family and rejects addresses in the wrong block when the port has two blocks.

Set `cidr` for IPv4 and `cidr6` for IPv6. Each optional gateway requires an address in the same family. Use `gateway` for IPv4 and `gateway6` for IPv6. Omitting an existing address or gateway removes it. With separate blocks, omitting one family’s address switches only its block to `manual`.

Resolve pending Proxmox network edits before updating a port. The overlay preserves comments, router advertisements, automatic IPv6 configuration and the MTU. An identical update skips the file write and port activation. If activation fails, it restores the previous file and attempts to reactivate the port.

### Uplink bridge

The overlay manages one bridge that connects the node to the external network. It saves the bridge definition in a separate file.

Both the active and pending network configurations must include [source /etc/network/interfaces.d/*](../patches/pve-manager-50-host-network.patch). The API rejects duplicate bridge definitions, including pending Proxmox changes.

### DHCP policy

The node uses one DHCP policy for all interfaces. `wait` controls whether the node waits for a lease when it starts an interface. `use_dns` controls whether the client requests DNS settings.

The client must use one global request list. If the client requests DNS settings, the list must include the domain name, name servers, and search domains.

### Address translation

Masquerading lets guests share the external interface's address. The overlay manages one dedicated firewall table. The firewall service must remove only that table when it stops.

The API rejects attempts to rename the table or overwrite unrelated rules. The node checks new rules with `nft --check` before saving them.

## Host artifact methods

| Method | Path | Requirement |
| --- | --- | --- |
| `POST` | `/nodes/{node}/host-artifacts/{target}/stage` | `Sys.HostArtifacts.Modify` on `/nodes/{node}` |
| `POST` | `/nodes/{node}/host-artifacts/{target}` | `Sys.HostArtifacts.Modify` on `/nodes/{node}` |
| `GET` | `/nodes/{node}/host-artifacts/{target}` | `Sys.HostArtifacts.Audit` on `/nodes/{node}` |
| `GET` | `/nodes/{node}/host-artifacts/{target}/units/{name}` | `Sys.HostArtifacts.Audit` on `/nodes/{node}` |
| `POST` | `/nodes/{node}/host-artifacts/{target}/units/{name}` | `Sys.HostArtifacts.Modify` on `/nodes/{node}` |
| `PUT` | `/nodes/{node}/host-artifacts/{target}/secrets/{field}` | `Sys.HostSecrets.Modify` on `/nodes/{node}` |

Each method runs as root in `pvedaemon` on `{node}`. `{target}` is the lowercase hexadecimal SHA-256 of the UTF-8 bytes of a workspace selector. The installer accepts every selector that `validateWorkspaceSelector` in configsctl accepts, including nested selectors and selectors with underscores.

### Host policy

The OpenTofu overlay module in `agoodkind/configs` writes the policy files over root SSH. The API cannot change them. A request reads only the policy file of its target. The install request does not read or check the trusted root. A request fails with the path when a required file does not exist. An invalid policy file of another target does not change the result.

The installer relies on valid policy files and does not compare one target policy with another. Policy provisioning must reject two policies of one host that both list the same path in `directories[]`, even when their mode, owner, and group match. Policy provisioning must also reject a path that one policy lists in `directories[]` and another policy of the host lists in `parent_directories[]`. Policy provisioning must also reject policies when an owned directory of one target equals or contains a file, a secret `storage_path`, an owned directory, or an inspect-only parent of another target on the host. This requirement applies to implicit ancestors. The comparison uses clean absolute paths and matches whole path components. For example, `/etc/mwan` contains `/etc/mwan/a.conf` and does not contain `/etc/mwanctl`. Sibling directories of two targets stay valid. The physical host workspace or the operating system manages a directory that several targets use, and each of those targets lists it in `parent_directories[]`. Task 4 in `agoodkind/configs` implements and tests these checks.

Host files:

| Path | Content |
| --- | --- |
| `/etc/pve-overlay/host-artifacts/targets/<target>.json` | Policy of one target |
| `/etc/pve-overlay/host-artifacts/trusted_root.jsonl` | Output of `gh attestation trusted-root --hostname github.com` |
| `/var/lib/pve-overlay/host-artifacts/<target>/stages/<stage>` | Staged bytes, with `<stage>.json` for the user, kind, and creation time |
| `/var/lib/pve-overlay/host-artifacts/<target>/journal.json` | Journal of an incomplete file transaction |
| `/var/lib/pve-overlay/host-artifacts/<target>/installed.json` | Installed record |
| `/var/lib/pve-overlay/host-artifacts/<target>/secrets.json` | Secret record: version, SHA-256 of the storage file content, and outstanding consumer restarts of each field |
| `/run/lock/pve-overlay-host-artifact-<target>.lck` | Lock file of the target |

The policy file and each directory above it must belong to root, must not be writable by the group or other users, and must not be a symbolic link. The same rule applies to the trusted root.

Policy fields:

| Field | Value |
| --- | --- |
| `workspace` | Exact workspace selector. Its SHA-256 must equal `<target>`. |
| `node` | Proxmox node name. It must equal the local node name. |
| `environment` | Environment name, such as `testbed` |
| `configuration.repository` | Repository that built the archive, such as `agoodkind/configs` |
| `configuration.workflow_uri` | Complete workflow identity, such as `https://github.com/agoodkind/configs/.github/workflows/ci.yml@refs/heads/main` |
| `configuration.source_ref` | Source ref of the build, such as `refs/heads/main` |
| `configuration.signer_digest` | Optional 40-character signer revision |
| `configuration.max_archive_bytes` | Largest archive stage |
| `configuration.max_bundle_bytes` | Largest bundle stage |
| `directories[]` | Each entry has the `path`, `mode`, `owner`, and `group` of a directory that the target owns. An install may create the directory or change its owner and mode. |
| `parent_directories[]` | Optional. Each entry has the `path` of an inspect-only parent directory and may also have all three of `mode`, `owner`, and `group`. An install checks the directory and never creates or changes it. |
| `files[]` | `path`, `mode`, `owner`, and `group` of each file that an archive may write |
| `secret_fields[]` | Optional. `name`, `storage_path`, `mode`, `owner`, `group`, `pattern`, `min_length`, `max_length`, and `consumer_units` of each secret field |
| `programs[]` | This optional JSON array defines the programs that the target may install. |

A program is an executable that a target installs together with its configuration archive. Each program comes from its own repository and its own release archive.

Each `programs[]` entry requires exactly the following keys, and the policy rejects unknown keys.

| Key | Requirement |
|---|---|
| `name` | The value starts with a lowercase letter and contains only lowercase letters, digits, or `-` after that letter. Each name is unique within the policy. |
| `repository` | The value specifies the repository that built the program archive, such as `agoodkind/mwan`. |
| `workflow_uri` | The value specifies the complete workflow identity of the build, such as `https://github.com/agoodkind/mwan/.github/workflows/release.yml@refs/tags/v1.0.0`. |
| `source_ref` | The value specifies the source ref of the build. |
| `path` | The value specifies the absolute destination path of the executable and follows the same rules as other policy paths. Each path is unique within `programs`. |
| `mode` | The value contains `0` followed by three octal digits. |
| `owner` | The value specifies an account name. |
| `group` | The value specifies a group account name. |
| `max_archive_bytes` | The value is a positive integer. |
| `max_bundle_bytes` | The value is a positive integer. |

A program `path` cannot equal a policy file path, an owned directory, an inspect-only parent directory, or a secret `storage_path` of the same target.

A policy rejects unknown fields. Each path is absolute, does not contain empty, `.`, or `..` components, and is outside `/etc/pve-overlay` and `/var/lib/pve-overlay`. A mode has the form `0` followed by three octal digits.

### Stage method

The request has `kind`, `offset`, `data`, and `stage`, with an optional `program` parameter.

The host accepts the following stage kinds.

| `kind` | Content | `program` requirement |
|---|---|---|
| `archive` | The stage stores the configuration archive. | The request must omit `program`. |
| `bundle` | The stage stores the attestation bundle of the configuration archive. | The request must omit `program`. |
| `program` | The stage stores a program archive. | The request must include `program`. |
| `program-bundle` | The stage stores the attestation bundle of a program archive. | The request must include `program`. |

The `program` value specifies the name of an entry in the policy `programs`. The host rejects an unknown program name or a request that violates the `program` requirement for its kind.

The `data` parameter accepts at most 128 KiB of base64. Offset 0 creates a stage, and the request omits `stage`. Every other offset must equal the current stage length, and the request must include `stage`. The response returns `stage`, 32 hexadecimal characters that the host chooses, and `length`.

The stage record stores the authenticated user, target, kind, and program name. Each later chunk must match those values. The host rejects a chunk from another user or for another target, kind, or program.

The host applies the following size limits.

| `kind` | Size limit |
|---|---|
| `archive` | The host uses `max_archive_bytes` from `configuration`. |
| `bundle` | The host uses `max_bundle_bytes` from `configuration`. |
| `program` | The host uses `max_archive_bytes` from the program policy entry. |
| `program-bundle` | The host uses `max_bundle_bytes` from the program policy entry. |

Each stage call deletes stages of the same target that are older than one hour unless the journal lists them.

### Install method

The request has `release-tag`, `asset`, `sha256`, `source-revision`, `archive-stage`, and `bundle-stage`. The optional `program-stages` parameter accepts a comma separated list of `<name>=<archive-stage>:<bundle-stage>` entries. Each entry specifies a program name and its archive and bundle stages.

The method checks the policy, the node, and all stages in the request, then starts a `hostartifact` task and returns its UPID. The task takes the target lock with a 10-second timeout and runs these steps:

1. The task restores the files of an incomplete journal without running `gh` or using the network. It then checks all stages in the request.
2. The task checks that the trusted root exists and meets the trusted root ownership and mode rules. Journal restoration has already completed if this check or a later `gh` command fails.
3. The task runs `/usr/bin/gh attestation verify` on the configuration archive with `--hostname github.com`, `--repo`, `--cert-identity`, `--source-digest`, `--source-ref`, `--signer-digest` when the policy has `signer_digest`, `--deny-self-hosted-runners`, `--bundle`, `--custom-trusted-root`, and `--format json`. The environment contains only `HOME` and `GH_CONFIG_DIR`, both set to the path of a new directory with mode `0700`, and `GH_HOST=github.com`. The task requires a subject with the requested `asset` and `sha256` in every verified statement and compares the SHA-256 of the archive with `sha256`. The task then checks the archive and the manifest.
4. The task verifies each program archive separately under the checks in Program installation before writing the new files.
5. The task writes the changed files and the installed record.
6. The task deletes the configuration archive stage, the configuration bundle stage, and all program stages in the request.

The install task does not start, stop, restart, or reload a service.

The archive is a gzip POSIX ustar archive with `manifest.json` and one `files/<path without the leading slash>` member for each manifest file. The task rejects the archive before any write in these cases:

- A member is not a regular file, has a link target, or has mode bits outside 0777.
- A member name is absolute or contains a backslash or an empty, `.`, or `..` component.
- A member is missing, extra, or listed twice.
- A member size or SHA-256 differs from the manifest.
- The archive has data after its end marker or after the gzip stream.
- The host rejects a manifest that contains an unknown field, uses a `schema_version` other than 1 or 2, or specifies a `repository`, `source_revision`, `workspace`, `node`, or `environment` that differs from the policy, the request, or the local node.
- The host rejects a schema 1 manifest that contains `programs`. It rejects a schema 2 manifest that omits the required `programs` array or uses another type for it. The array may be empty.
- The host rejects the request before writing the new files if the names in the manifest `programs` and the names in `program-stages` differ.
- A manifest file or directory does not equal a policy entry in `path`, `mode`, `owner`, and `group`.
- The owner or group does not exist on the node.
- A parent of a destination is not a directory. A parent that the manifest does not list as an owned directory and the policy does not list as an inspect-only parent does not exist, does not belong to root, or permits the group or other users to write to it.
- An inspect-only parent directory does not exist, or it differs from the `mode`, `owner`, and `group` of its policy entry. When the policy entry does not list these values, the directory does not belong to root or permits the group or other users to write to it.
- The policy does not list a manifest directory in `directories[]`. This includes a directory that the policy lists only in `parent_directories[]`.
- A destination exists and is not a regular file.

The task compares each manifest file with the live file. A file with the same content, size, mode, owner, and group keeps its bytes and its `write_id`. The task writes each other file to a temporary file in the same directory, then renames it over the destination. It deletes each file of the earlier installed record that the manifest omits and that the policy lists. A manifest with an empty `files` list deletes every installed file of the target. An install that matches every live file writes only `installed.json`.

The task writes a journal listing each planned temporary file, backup, and directory before the first change. The task links each existing destination to a backup before it replaces or deletes the destination. When a step fails, the task renames each backup over its destination, deletes each new file that did not exist before, deletes the temporary files, and deletes each directory it created if the directory is empty. The journal lists only owned directories. The task restores the previous owner or mode of an existing owned directory only when the transaction changed that value and the directory still has the value that the transaction set. The task then fails with the original error. When the restore also fails, the error contains both messages. When the task stops before it finishes, the journal remains. The next install of the target restores the files in the same way before it checks the new archive. When the journal is in the committed phase, the restore step instead writes the installed record from the journal and deletes the backups.

### Program installation

The following example specifies the `program-stages` value for `mwan`:

```text
mwan=0123456789abcdef0123456789abcdef:fedcba9876543210fedcba9876543210
```

Each stage identifier contains exactly 32 lowercase hexadecimal characters. The host rejects `program-stages` entries in the following cases.

- A program appears more than once.
- A stage appears more than once anywhere in the request, including `archive-stage` and `bundle-stage`.
- An archive stage does not have kind `program`, or a bundle stage does not have kind `program-bundle`.
- The archive and bundle stages specify different programs, or either stage specifies a program other than the entry name.
- Either stage belongs to another user or target.
- The policy does not list the program.

Each schema 2 manifest `programs` entry requires exactly the following keys, and the host checks each value.

| Key | Requirement |
|---|---|
| `name` | The value specifies the program name. |
| `repository` | The value equals `repository` in the program policy entry. |
| `release_tag` | The value specifies the release tag of the program archive. |
| `asset` | The value specifies the release asset of the program archive. |
| `sha256` | The value contains 64 lowercase hexadecimal characters. |
| `source_revision` | The value contains a 40-character source revision. |
| `signer_revision` | The value contains a 40-character signer revision. |
| `member` | The value specifies the archive member that the task installs. |
| `member_sha256` | The value contains 64 lowercase hexadecimal characters. |
| `path` | The value equals `path` in the program policy entry. The host rejects a path that equals a policy file path or a secret `storage_path` of the target. |
| `mode` | The value equals `mode` in the program policy entry. |
| `owner` | The value equals `owner` in the program policy entry, and the account exists on the node. |
| `group` | The value equals `group` in the program policy entry, and the group exists on the node. |

For each program archive, the task runs `/usr/bin/gh attestation verify` with the same options as configuration archive verification, except for the following values.

| Option | Value |
|---|---|
| `--repo` | The task uses `repository` from the program policy entry. |
| `--cert-identity` | The task uses `workflow_uri` from the program policy entry. |
| `--source-ref` | The task uses `source_ref` from the program policy entry. |
| `--source-digest` | The task uses `source_revision` from the manifest program entry. |
| `--signer-digest` | The task uses `signer_revision` from the manifest program entry. |

Every verified statement must contain a subject with the manifest program `asset` and `sha256`. The task also compares the SHA-256 of the program archive with that `sha256`.

The task scans the whole program archive and requires exactly one regular member with the name in `member`. That member must have a SHA-256 equal to `member_sha256`. The task scans every other member, such as `README.md`, but does not install it.

The task installs the selected member at `path` with the `mode`, `owner`, and `group` from the program policy entry. It writes a temporary file in the destination directory, creates a backup and journal entry before replacement, and renames the temporary file over the destination. The file has a `write_id` equal to the UPID of the writing task. If the live file already has identical content, size, mode, owner, and group, the task does not rewrite its bytes or change its `write_id`.

The task deletes a program file when the earlier installed record lists the program and the new manifest omits it. The program policy path counts as a listed path for deletion.

The journal also lists the program stages of the install. A failed install leaves all request stages in place until their one-hour expiry.

A policy without `programs` is valid and defines a target without programs. A host with that policy processes requests as schema 1 did. It accepts schema 1 manifests, rejects the stage method's `program` parameter, rejects every `program-stages` entry because the policy does not list any programs, and returns an installed record without `programs`.

### Secret method

The request has `value` and `version`. `{field}` is the `name` of a secret field in the target policy. The method rejects other parameters, a field that the policy does not list, a value with a control character, and a value that does not match the length limits and the anchored `pattern` of the field. Responses, errors, task arguments, and task logs do not contain the value. The method then starts a `hostsecret` task and returns its UPID.

Secret field values:

| Field | Value |
| --- | --- |
| `name` | Field name of uppercase letters, digits, and `_` |
| `storage_path` | File with the line `<name>=<value>`. It is not a policy file or directory, and each field has its own file. |
| `mode`, `owner`, `group` | Metadata of the storage file |
| `pattern` | Regular expression that the whole value must match |
| `min_length`, `max_length` | Length limits of the value, from 1 to 512 |
| `consumer_units` | Service units that read the storage file |

The task takes the target lock with a 10-second timeout and restores an incomplete artifact journal first. A version lower than the recorded version fails. The recorded version with another value fails. When the version and value match the record, the storage file has the recorded content and metadata, and the record does not list an outstanding restart, the task does not change anything.

In every other case, the task records the version before it writes. When the storage file content differs, the task records a restart for each consumer unit that is running, then writes the file through a temporary file in the same directory and a rename. When only the mode, owner, or group differs, the task sets them on the existing file and does not record a restart. A unit counts as running when its systemd `ActiveState` is `active`, `activating`, `reloading`, or `refreshing`. The task then reads the `ActiveState` of each recorded unit. It runs `systemctl restart` for a unit that is running or `failed` and removes the unit from the record after the restart succeeds. It removes a unit that is `inactive`, `deactivating`, or `maintenance` from the record without starting it, and the task log reports the state. A failed or stopped task leaves the remaining restarts in the record. The next request for the field that passes the version checks checks the state of each remaining unit. A unit with a failed restart stays `failed` after `systemctl stop`, and the next request restarts it. An operator who wants the unit to stay stopped runs `systemctl reset-failed <unit>` before the retry. The unit is then `inactive`. The next request removes the restart from the record and does not start the unit.

### Read method

The response has `workspace`, `node`, `environment`, `state`, `installed`, `files`, `directories`, `observed_sha256`, and `secrets`. `secrets` has one entry for each secret field of the policy with `field`, `configured`, `restart_pending`, the recorded `version`, and the `sha256` of the storage file content. `restart_pending` is 1 when the secret record lists a consumer restart for a unit that the policy lists, and it is 0 otherwise. An entry does not list unit names. `configured` is 1 only when the storage file is a regular file with the `mode`, `owner`, and `group` of the policy. A storage file with other metadata has `configured` 0 and the SHA-256 of its actual content. An entry does not contain the value. `state` is `none` without an installed record, `interrupted` while the journal exists, and `committed` otherwise. The response returns `installed` as null when the target does not have an installed record. Otherwise, `installed` contains `release_tag`, `asset`, `sha256`, `source_revision`, `manifest_sha256`, `upid`, `user`, and `installed_at`. It contains a `programs` array only when the installed manifest lists at least one program. Each entry contains `name`, `repository`, `release_tag`, `asset`, `sha256`, `source_revision`, and `signer_revision`. A schema 1 install does not change the bytes of its installed record.

The `files` array lists each installed program path with the same fields as other files. A target without an installed record lists only policy files and does not list policy program paths.

`files` has one entry for each file of the installed record. Without a record, it has one entry for each policy file. Each entry has `path` and `present`, and the live `sha256`, `size`, `mode`, `owner`, `group`, `uid`, and `gid` of a present file. With a record, each entry also has `write_id` and `matches`. `matches` is 1 only when the live file has the recorded content, size, mode, owner, and group. `write_id` is the UPID of the task that last wrote the file.

`directories` has one entry for each owned directory of the installed record. Without a record, it has one entry for each owned directory of the policy. `directories` does not include inspect-only parent directories. Each entry has `path` and `present`, and the live `mode`, `owner`, `group`, `uid`, and `gid` of a present path. With a record, each entry also has `matches`, which is 1 only when the path is a directory with the recorded mode, owner, and group.

`observed_sha256` is the SHA-256 of the path, presence, SHA-256, size, mode, owner, and group of every listed live file and of the path, presence, type, mode, owner, and group of every listed directory. A change to one of these attributes changes the value. The read method does not change a file.

The Task 6 provider must plan a repair when a file or directory entry has `matches` 0, when `observed_sha256` differs from the value after the last install, or when a secret entry has `configured` 0 or a `sha256` other than the SHA-256 of the applied content. The provider must plan a secret write while a secret entry has `restart_pending` 1. An install of the same archive repairs file and directory metadata. A request for a secret field with the recorded version and value repairs the storage file metadata and completes the recorded restarts. The request does not restart consumers for the metadata repair.

## Tokens

A token with `privsep=1` has a privilege on a path only when both the token and the owning user have it there. A token ACL entry without a matching user ACL entry grants no access.
