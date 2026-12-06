# Ubuntu 24.04 as a server: fvm boots its systemd (the fvm.init label),
# services start by themselves, and it has SSH, sudo and the tools a fresh
# VDS comes with.
FROM ubuntu:24.04

LABEL fvm.init="systemd" \
      org.opencontainers.image.source="https://github.com/MeFax/fvm-images" \
      org.opencontainers.image.description="Ubuntu 24.04 with systemd, SSH and server tools, for fvm"

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        systemd systemd-sysv udev systemd-timesyncd libpam-systemd dbus \
        openssh-server sudo ca-certificates gnupg lsb-release apt-transport-https \
        curl wget iproute2 iputils-ping net-tools dnsutils traceroute netcat-openbsd \
        vim nano less htop tmux screen bash-completion \
        git rsync unzip zip xz-utils bzip2 \
        cron logrotate procps psmisc lsof strace file jq python3 tzdata && \
    rm -rf /var/lib/apt/lists/*

# policy-rc.d is a container leftover that keeps installed packages from
# starting their services.
RUN rm -f /usr/sbin/policy-rc.d

# Every VM gets a machine id of its own (fvm writes it at first boot) and
# SSH host keys of its own (made by this unit at first boot).
RUN : > /etc/machine-id && \
    rm -f /var/lib/dbus/machine-id /etc/ssh/ssh_host_* && \
    printf '%s\n' \
        '[Unit]' \
        'Description=Generate SSH host keys' \
        'ConditionPathExists=!/etc/ssh/ssh_host_ed25519_key' \
        'Before=ssh.service' \
        '' \
        '[Service]' \
        'Type=oneshot' \
        'ExecStart=/usr/bin/ssh-keygen -A' \
        '' \
        '[Install]' \
        'WantedBy=multi-user.target' \
        > /etc/systemd/system/ssh-host-keys.service && \
    systemctl enable ssh-host-keys.service ssh.socket

# fvm sets up the network and owns the console: nothing may wait for a
# network manager or prompt at first boot.
RUN systemctl mask systemd-firstboot.service systemd-networkd-wait-online.service

CMD ["/bin/bash"]
