#!/usr/bin/env bash
# Install NixOS straight from this flake, without Calamares (no mouse needed).
# Run on the NixOS live ISO, ideally over SSH from another machine (see README):
#
#   sudo bash install.sh <host> <disk>           # e.g. thinktop /dev/nvme0n1
#   sudo bash install.sh <host> <disk> --luks    # same, with disk encryption
#
# Layout (UEFI): 1 GiB EFI partition (/boot) + rest as ext4 root (optionally
# inside LUKS). No swap partition. THE WHOLE DISK IS ERASED.
set -euo pipefail

REPO="https://github.com/andri-berger/nix-os.git" # this repo
USER_NAME="andriberger"                             # same as hosts/user.nix

HOST="${1:?usage: install.sh <host> <disk> [--luks]}"
DISK="${2:?usage: install.sh <host> <disk> [--luks]}"
LUKS="${3:-}"
DIR="/mnt/home/$USER_NAME/__nixos__"
export NIX_CONFIG="experimental-features = nix-command flakes"
git() { nix shell nixpkgs#git -c git "$@"; }

[ "$(id -u)" = 0 ] || { echo "run with sudo"; exit 1; }
[ -d /sys/firmware/efi ] || { echo "not booted in UEFI mode"; exit 1; }
[ -b "$DISK" ] || { echo "$DISK is not a disk; see lsblk"; exit 1; }

# /dev/nvme0n1 -> /dev/nvme0n1p1, /dev/sda -> /dev/sda1
if [[ "$DISK" =~ [0-9]$ ]]; then P="${DISK}p"; else P="$DISK"; fi

lsblk "$DISK"
read -rp "Erase $DISK completely and install '$HOST'? Type YES: " ok
[ "$ok" = YES ] || exit 1

echo "== Partitioning"
umount -R /mnt 2>/dev/null || true
wipefs -af "$DISK"
parted -s "$DISK" -- \
  mklabel gpt \
  mkpart ESP fat32 1MiB 1GiB \
  set 1 esp on \
  mkpart root 1GiB 100%
udevadm settle

mkfs.fat -F 32 -n BOOT "${P}1"
if [ "$LUKS" = "--luks" ]; then
  echo "== Encryption: choose the disk password (asked at every boot)"
  cryptsetup luksFormat --type luks2 "${P}2"
  cryptsetup open "${P}2" cryptroot
  ROOT=/dev/mapper/cryptroot
else
  ROOT="${P}2"
fi
mkfs.ext4 -F -L nixos "$ROOT"

echo "== Mounting"
mount "$ROOT" /mnt
mkdir -p /mnt/boot
mount -o umask=077 "${P}1" /mnt/boot

echo "== Hardware config + flake"
nixos-generate-config --root /mnt # also records the LUKS device, if any
git clone "$REPO" "$DIR"
[ -d "$DIR/hosts/$HOST" ] || { echo "no hosts/$HOST in the repo"; exit 1; }
cp /mnt/etc/nixos/hardware-configuration.nix "$DIR/hosts/$HOST/"
git -C "$DIR" add "hosts/$HOST/hardware-configuration.nix" # flakes only see tracked files

echo "== SSH host key (agenix decrypts secrets with it)"
# The host keeps the same key across reinstalls: it is restored from KeePassXC,
# checked against secrets/keys.nix. Only a host without one there gets a new key.
KEY=/mnt/etc/ssh/ssh_host_ed25519_key
mkdir -p /mnt/etc/ssh
expected=$(nix eval --raw --file "$DIR/secrets/keys.nix" "$HOST.host" 2>/dev/null || true)
NEW_KEY=""
if [ -n "$expected" ]; then
  while :; do
    echo "Paste the private host key of $HOST (from KeePassXC), then Ctrl-D:"
    (umask 077 && cat > "$KEY")
    got=$(ssh-keygen -y -f "$KEY" 2>/dev/null | cut -d' ' -f1,2 || true)
    [ "$got" = "$(echo "$expected" | cut -d' ' -f1,2)" ] && break
    echo "That is not the key in secrets/keys.nix ($HOST.host), try again."
  done
  echo "$expected" > "$KEY.pub"
else
  echo "No host key for $HOST in secrets/keys.nix yet: creating a new one."
  ssh-keygen -q -t ed25519 -N "" -C "root@$HOST" -f "$KEY"
  NEW_KEY=1
fi

echo "== Installing (takes a while)"
nixos-install --flake "$DIR#$HOST" --no-root-passwd

echo "== Password for $USER_NAME"
nixos-enter --root /mnt -c "passwd $USER_NAME"
nixos-enter --root /mnt -c "chown -R $USER_NAME:users /home/$USER_NAME"

echo
echo "Done. Before rebooting, on the machine you are connected from:"
echo "  Fetch the generated hardware config and commit it (if it changed):"
echo "    scp nixos@<ip>:$DIR/hosts/$HOST/hardware-configuration.nix hosts/$HOST/"
if [ -n "$NEW_KEY" ]; then
  cat <<EOF
  New host key: save the private key in KeePassXC (sudo cat $KEY),
  put the public one in secrets/keys.nix ($HOST.host), then
    cd secrets && RULES=agenix-rules.nix agenix -r
  commit and push. Public key:
    $(cat "$KEY.pub")
EOF
fi
cat <<EOF
Then reboot here, log in as $USER_NAME, and run
  cd ~/__nixos__ && git stash && git pull && git stash drop
  sudo nixos-rebuild switch --flake .#$HOST
EOF
