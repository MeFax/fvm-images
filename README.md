# fvm-images

Guest kernel and official image recipes for [fvm](https://github.com/MeFax/fvm).

## Kernel

One Linux LTS kernel for every fvm VM, on both hypervisors:

- **virtio** for Cloud Hypervisor on Linux hosts,
- **VMBus** (storvsc, netvsc, hv_sock, 9p) for HCS on Windows hosts.

Everything is built in; there are no modules, because the initramfs carries
only the fvm agent. Beyond the basics it enables what fvm's use cases need:
erofs and overlayfs for images, namespaces and cgroups for containers inside
VMs, tun and WireGuard for VPN labs, nftables and iptables, BPF, kprobes
and uprobes with BTF for analysis tools, and KVM and binder for VMs with
`--nested` (Android emulators, QEMU, Waydroid).

```sh
kernel/build.sh out/      # vmlinux, bzImage, config, SHA256SUMS
```

The script downloads the version in [`kernel/VERSION`](kernel/VERSION) from
kernel.org, checks it against the published checksums, configures it from
`x86_64_defconfig` + `kvm_guest.config` + [`kernel/fvm.config`](kernel/fvm.config),
and fails if any requested option did not take effect. Debug info is stripped
after BTF generation.

Build dependencies (Debian/Ubuntu): `build-essential bc flex bison libelf-dev
libssl-dev dwarves`.

To use a local build with fvm:

```sh
cp out/vmlinux ~/.local/share/fvm/runtime/vmlinux
```

## Images

[`images/ubuntu-server`](images/ubuntu-server/Dockerfile) is Ubuntu 24.04 as
a server: fvm boots its systemd (the image carries `LABEL fvm.init=systemd`),
so services start by themselves and `systemctl` works, and it comes with
OpenSSH, sudo, cron and the usual tools. Every VM gets its own machine id and
SSH host keys at first boot.

```sh
fvm run -d --name web --mem 2G ubuntu-server
fvm shell web
```

The `images` workflow publishes it as `ghcr.io/mefax/ubuntu-server` (tags
`24.04` and `latest`) on every change and weekly, for security updates.

## Releases

The `kernel` workflow builds on demand or for `kernel-*` tags and publishes
the files as a GitHub release.

## License

The kernel is Linux, under GPL-2.0. Each release is built, unmodified, from
the kernel.org source named in [`kernel/VERSION`](kernel/VERSION) with
[`kernel/fvm.config`](kernel/fvm.config); the release's `config` file is its
exact configuration. The rest of this repository has no license: all rights
reserved.
