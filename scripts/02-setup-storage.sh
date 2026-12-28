#!/usr/bin/env bash
# Run as root. Creates LVM + XFS storage mounted at /srv/podguard (persistent via fstab).
# Usage: ./02-setup-storage.sh /dev/sdb [SIZE]   (the device will be used by LVM - DATA ON IT IS LOST)
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Run as root"; exit 1; }
DEVICE="${1:?Usage: $0 /dev/<spare-disk> [size, default 5G]}"
SIZE="${2:-5G}"
VG=vg_podguard
LV=lv_data
MNT=/srv/podguard

read -r -p "This will use $DEVICE for LVM and may destroy data on it. Type YES to continue: " ok
[ "$ok" = "YES" ] || { echo "Aborted"; exit 1; }

pvcreate "$DEVICE"
vgcreate "$VG" "$DEVICE"
lvcreate -L "$SIZE" -n "$LV" "$VG"
mkfs.xfs "/dev/$VG/$LV"

mkdir -p "$MNT"
UUID=$(blkid -s UUID -o value "/dev/$VG/$LV")
echo "UUID=$UUID $MNT xfs defaults 0 0" >> /etc/fstab
systemctl daemon-reload
mount -a

mkdir -p "$MNT/pgdata"
chown podguard:podguard "$MNT" "$MNT/pgdata"
chmod 700 "$MNT/pgdata"
echo "Storage ready:"; df -h "$MNT"
