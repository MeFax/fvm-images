#!/usr/bin/env bash
# Builds the fvm guest kernel.
#
#   kernel/build.sh [OUT_DIR]
#
# Downloads the version in kernel/VERSION from kernel.org, checks it against
# the signed checksum list, configures it from x86_64_defconfig +
# kvm_guest.config + fvm.config, verifies that every requested option took
# effect, and writes vmlinux, bzImage and config to OUT_DIR (default: out/).
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
out="$(realpath -m "${1:-$here/../out}")"
version="$(tr -d '[:space:]' < "$here/VERSION")"
major="${version%%.*}"
work="${FVM_KERNEL_WORK:-$HOME/.cache/fvm-kernel}"
src="$work/linux-$version"
tarball="$work/linux-$version.tar.xz"

mkdir -p "$work" "$out"

if [[ ! -d "$src" ]]; then
    base="https://cdn.kernel.org/pub/linux/kernel/v$major.x"
    echo "==> downloading linux-$version"
    curl -fsSL -o "$tarball" "$base/linux-$version.tar.xz"
    curl -fsSL -o "$work/sha256sums.asc" "$base/sha256sums.asc"
    expected="$(grep " linux-$version.tar.xz\$" "$work/sha256sums.asc" | cut -d' ' -f1)"
    actual="$(sha256sum "$tarball" | cut -d' ' -f1)"
    if [[ -z "$expected" || "$expected" != "$actual" ]]; then
        echo "checksum mismatch for linux-$version.tar.xz" >&2
        exit 1
    fi
    tar -xf "$tarball" -C "$work"
fi

cd "$src"
echo "==> configuring"
# merge_config.sh splits its arguments on spaces; give it a path without any.
cp "$here/fvm.config" "$work/fvm.config"
make -s x86_64_defconfig kvm_guest.config
scripts/kconfig/merge_config.sh -m -O . .config "$work/fvm.config" > /dev/null
make -s olddefconfig

# merge_config only warns about options that did not stick; fail instead.
missing=0
while IFS= read -r line; do
    case "$line" in
        CONFIG_*=*)
            if ! grep -qx "$line" .config; then
                echo "option not applied: $line (got: $(grep "^${line%%=*}=" .config || echo unset))" >&2
                missing=1
            fi
            ;;
        "# CONFIG_"*" is not set")
            option="${line#\# }"; option="${option%% *}"
            if grep -q "^$option=" .config; then
                echo "option still set: $option" >&2
                missing=1
            fi
            ;;
    esac
done < "$here/fvm.config"
if [[ "$missing" -ne 0 ]]; then
    exit 1
fi

echo "==> building ($(nproc) jobs)"
make -s -j"$(nproc)" vmlinux bzImage

# DWARF is only needed to generate BTF; drop it and keep .BTF, so tools
# like bpftrace work in the guest without a 300 MB kernel image.
objcopy --strip-debug vmlinux "$out/vmlinux"
cp arch/x86/boot/bzImage "$out/bzImage"
cp .config "$out/config"
(cd "$out" && sha256sum vmlinux bzImage config > SHA256SUMS)
echo "==> done: $out ($(du -h "$out/vmlinux" | cut -f1) vmlinux, linux $version)"
