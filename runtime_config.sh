#!/usr/bin/env bash
set -euo pipefail

HOSTNAME=$(cat /etc/hostname)

if ! git diff --quiet @{1} HEAD -- config/common/; then
    if ! git diff --quiet @{1} HEAD -- config/common/cmdline.d/; then
    echo "Updating cmdline.d..."
    rm -rfv /etc/cmdline.d/*
    install -vm644 config/common/cmdline.d/* /etc/cmdline.d/
    fi

    if ! git diff --quiet @{1} HEAD -- config/common/initcpio/install/; then
        echo "Copy initcpio hooks..."
        rm -rfv /etc/initcpio/install/*
        install -vm644 config/common/initcpio/install/* /etc/initcpio/install/
    fi

    if ! git diff --quiet @{1} HEAD -- config/common/kanidm/; then
        echo "Copy kanidm configuration & restart daemon..."
        rm -rfv /etc/kanidm/*
        install -vm644 config/common/kanidm/* /etc/kanidm/
        systemctl restart kanidm-unixd.service
    fi

    if ! git diff --quiet @{1} HEAD -- config/common/pacman/hooks/; then
        echo "Updating pacman hooks..."
        rm -rfv /etc/pacman.d/hooks/*
        install -vm644 config/common/pacman/hooks/* /etc/pacman.d/hooks/
    fi

    if ! git diff --quiet @{1} HEAD -- config/common/pacman/scripts/; then
        echo "Updating pacman scripts..."
        rm -rfv /etc/pacman.d/scripts/*
        install -vm744 config/common/pacman/scripts/* /etc/pacman.d/scripts/
    fi

    if ! git diff --quiet @{1} HEAD -- config/common/pam.d/; then
        echo "Copy PAM configuration..."
        install -vm644 config/common/pam.d/* /etc/pam.d/
    fi

    if ! git diff --quiet @{1} HEAD -- config/common/sudoers.d/; then
        echo "Install sudoers configuration..."
        rm -rfv /etc/sudoers.d/*
        install -vm440 config/common/sudoers.d/* /etc/sudoers.d/
    fi

    if ! git diff --quiet @{1} HEAD -- config/common/nsswitch.conf; then
        echo "Copy nsswitch.conf..."
        install -vm644 config/common/nsswitch.conf /etc/nsswitch.conf
    fi

    if ! git diff --quiet @{1} HEAD -- config/common/subuid; then
        echo "Copying subuid/gid file..."
        install -vm644 config/common/subuid /etc/subuid
        install -vm644 config/common/subgid /etc/subgid
        podman system migrate
    fi
fi

if ! git diff --quiet @{1} HEAD -- config/hosts/$HOSTNAME/fstab; then
    echo "Copy fstab..."
    install -vm644 config/hosts/$HOSTNAME/fstab /etc/fstab
    mount -a
fi

if ! git diff --quiet @{1} HEAD -- config/hosts/$HOSTNAME/hosts; then
    echo "Copy hosts..."
    install -vm644 config/hosts/$HOSTNAME/hosts /etc/hosts
    mount -a
fi

if ! git diff --quiet @{1} HEAD -- config/hosts/$HOSTNAME/exports; then
    echo "Copy exports..."
    install -vm644 config/hosts/$HOSTNAME/exports /etc/exports
    exportfs -arv
fi

if ! git diff --quiet @{1} HEAD -- config/hosts/$HOSTNAME/letsencrypt/hooks/deploy/; then
    echo "Copying letsencrypt hooks..."
    rm -rfv /etc/letsencrypt/renewal-hooks/deploy/*
    install -vm744 config/hosts/$HOSTNAME/letsencrypt/hooks/deploy/* /etc/letsencrypt/renewal-hooks/deploy/
fi

if ! git diff --quiet @{1} HEAD -- config/hosts/$HOSTNAME/modprobe.d/; then
    echo "Updating modprobe.d..."
    rm -rfv /etc/modprobe.d/*
    install -vm644 config/hosts/$HOSTNAME/modprobe.d/* /etc/modprobe.d/
fi

if [[ "$HOSTNAME" == "koakuma" ]]; then
    echo "Modifying mkinitcpio.conf for ZFS..."
    sed -i 's/MODULES=()/MODULES=(zfs)/' /etc/mkinitcpio.conf
    sed -i 's/HOOKS=(base .*/HOOKS=(base udev autodetect microcode modconf kms keyboard keymap consolefont block zfs filesystems)/' /etc/mkinitcpio.conf
fi

if [[ "$HOSTNAME" == "patchouli" ]]; then
    echo "Modifying mkinitcpio.conf for ZFS..."
    sed -i 's/MODULES=()/MODULES=(zfs)/' /etc/mkinitcpio.conf
    sed -i 's/HOOKS=(base .*/HOOKS=(base udev autodetect microcode modconf kms keyboard keymap consolefont block zfs zfs-nocache filesystems)/' /etc/mkinitcpio.conf
fi

if ! git diff --quiet @{1} HEAD -- config/hosts/$HOSTNAME/samba/smb.conf; then
    echo "Install samba configuration..."
    install -vm644 config/hosts/$HOSTNAME/samba/smb.conf /etc/samba/smb.conf
    systemctl restart smb
fi

if ! git diff --quiet @{1} HEAD -- config/hosts/$HOSTNAME/systemd/; then
    echo "Install systemd units..."
    install -vm644 config/hosts/$HOSTNAME/systemd/* /etc/systemd/system/
    systemctl daemon-reload
fi

if ! git diff --quiet @{1} HEAD -- config/hosts/$HOSTNAME/nvoc/; then
    echo "Install NVOC config files..."
    install -vm644 config/hosts/$HOSTNAME/nvoc/* /etc/nvoc/
fi

if ! git diff --quiet @{1} HEAD -- config/hosts/$HOSTNAME/zrepl/; then
    echo "Install zrepl configuration..."
    rm -rfv /etc/zrepl/jobs.d/*
    install -vm644 config/hosts/$HOSTNAME/zrepl/jobs.d/* /etc/zrepl/jobs.d/
    install -vm644 config/hosts/$HOSTNAME/zrepl/zrepl.yml /etc/zrepl/zrepl.yml
    systemctl restart zrepl
fi

if ! git diff --quiet @{1} HEAD -- config/hosts/$HOSTNAME/nfs/; then
    echo "Install NFS server configuration..."
    rm -rfv /etc/nfs.conf.d/*
    install -vm644 config/hosts/$HOSTNAME/nfs/* /etc/nfs.conf.d/
    systemctl restart nfsv4-server
fi

if ! git diff --quiet @{1} HEAD -- config/hosts/$HOSTNAME/podman/quadlets/; then
    echo "Copying quadlets..."
    rm -rfv /etc/containers/systemd/*
    cp -rv config/hosts/$HOSTNAME/podman/quadlets/* /etc/containers/systemd/

    echo "Reloading systemctl daemon..."
    systemctl daemon-reload
fi

if ! git diff --quiet @{1} HEAD -- config/hosts/$HOSTNAME/podman/config/kanidm/server.toml; then
    echo "Copying kanidm config..."
    install -vm640 -o100000 -g101000 config/hosts/$HOSTNAME/podman/config/kanidm/server.toml /var/lib/containers/storage/volumes_zroot/kanidm/
fi

if ! git diff --quiet @{1} HEAD -- config/hosts/$HOSTNAME/networkd/; then
    echo "Copying network interface configuration..."
    rm -rfv /etc/systemd/network/*
    install -vm644 config/hosts/$HOSTNAME/networkd/* /etc/systemd/network/

    echo "Restarting networking services..."
    systemctl restart systemd-networkd.service
    systemctl restart systemd-resolved.service
fi
