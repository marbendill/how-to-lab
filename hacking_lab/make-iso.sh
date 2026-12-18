#!/usr/bin/env bash
# Makes a copy of the Ubuntu Server installer ISO that installs "ubuntu-server" with no questions:
# autoinstall.yaml at the root of the disc, and "autoinstall" (no confirmation) on the boot menu's kernel line.
# The original ISO is not changed. Needs xorriso (macOS: brew install xorriso; Linux: apt install xorriso).
#
#   LAB_PASSWORD='choose-one' ./make-iso.sh ubuntu-26.04.1-live-server-arm64.iso ubuntu-lab-autoinstall.iso
set -euo pipefail

src=${1:?usage: make-iso.sh <ubuntu-live-server.iso> <output.iso>}
out=${2:?usage: make-iso.sh <ubuntu-live-server.iso> <output.iso>}
pw=${LAB_PASSWORD:?set LAB_PASSWORD to the password of the lab user on ubuntu-server}
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

hash=$(openssl passwd -6 "$pw")
sed "s|@PASSWORD_HASH@|$hash|" "$here/autoinstall/autoinstall.yaml.in" > "$work/autoinstall.yaml"

xorriso -osirrox on -indev "$src" -extract /boot/grub/grub.cfg "$work/grub.cfg" 2>/dev/null
chmod u+w "$work/grub.cfg"
grep -q 'linux  */casper/vmlinuz' "$work/grub.cfg" || { echo "make-iso: no casper kernel line in grub.cfg" >&2; exit 1; }
# Boot the first entry after 1 s, with "autoinstall" before the "---" that ends the installer's arguments.
sed -i.bak -e 's/^set timeout=.*/set timeout=1/' \
           -e 's|\(linux  */casper/vmlinuz.*\) ---|\1 autoinstall ---|' "$work/grub.cfg"
grep -q 'autoinstall ---' "$work/grub.cfg" || { echo "make-iso: could not add autoinstall" >&2; exit 1; }

rm -f "$out"
xorriso -indev "$src" -outdev "$out" \
  -map "$work/grub.cfg" /boot/grub/grub.cfg \
  -map "$work/autoinstall.yaml" /autoinstall.yaml \
  -boot_image any replay
echo "make-iso: wrote $out"
