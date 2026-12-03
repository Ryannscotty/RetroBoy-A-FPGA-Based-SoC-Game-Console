#!/bin/bash
# Copy the latest Yocto boot files to the Cora's SD card boot partition.
# Usage: ./deploy-sd.sh /dev/sdX1
set -e
IMG=$PWD/poky/build/tmp/deploy/images/zynq-cora-sdt-retroboy
ROOTFS=core-image-minimal-zynq-cora-sdt-retroboy.rootfs.cpio.gz.u-boot
CARD=/dev/sda 
PART={$CARD}1
MNT=$PWD/poky/build/tmp/deploy/images/zynq-cora-sdt-retroboy/SDCARD_BOOT

# Safety: never touch the laptop's own drive, and only write to a FAT partition
case "$PART" in /dev/nvme*) echo "Refusing: $PART is the laptop's drive"; exit 1;; esac
[ "$(lsblk -no FSTYPE "$PART")" = "vfat" ] || { echo "Refusing: $PART is not a FAT partition"; exit 1; }

# Check the build output is complete and has the device tree fix
for f in boot.bin boot.scr uImage system.dtb $ROOTFS; do
    [ -e "$IMG/$f" ] || { echo "Missing $f in $IMG"; exit 1; }
done
fdtget "$IMG/system.dtb" / compatible | grep -q 'xlnx,zynq-7000' \
    || { echo "system.dtb is missing xlnx,zynq-7000"; exit 1; }

# Copy
sudo umount "$PART" 2>/dev/null || true
sudo mount "$PART" "$MNT"
sudo rm -f "$MNT/uboot.env"          # drop any settings saved earlier with saveenv
sudo cp "$IMG/boot.bin" "$MNT/BOOT.BIN"
sudo cp "$IMG/boot.scr" "$IMG/uImage" "$IMG/system.dtb" "$MNT/"
sudo cp "$IMG/$ROOTFS" "$MNT/rootfs.cpio.gz.u-boot"
sync
ls -lh "$MNT"
sudo umount "$MNT"
echo "SD card ready"
