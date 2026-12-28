#!/bin/sh
#
# Pack the HiSilicon boards' images for the OEM U-Boot's flash layout.
#
# The OEM U-Boot is kept, and it decides the layout:
#
#   0x000000  uboot       256K   not written
#   0x040000  env          64K   not written
#   0x050000  rootfs    13952K   this script's output, see below
#   0xDF0000  data/rootfs_data 2M   not written
#   0xFF0000  devinfo      64K   not written
#
# rootfs (mtd2, 0xDA0000 bytes) holds a squashfs at its start and, at +0x9EE000
# (flash 0xA3E000), a FIT with the kernel and dtb: the OEM `load_kernel` finds
# the FIT there. The kernel takes its partition table from U-Boot's mtdparts on
# the command line, so the FIT carries a plain zImage (an appended dtb would
# make the kernel ignore U-Boot's and its bootargs).
#
# Writes into the images directory:
#   kernel.fit             FIT: zImage + hi3516cv610-demb.dtb, same ITS shape as stock
#   stageB_rootfs.bin      squashfs padded with 0xFF to 64K, for flash 0x50000
#   mtd2.bin               whole rootfs partition: squashfs, zeros, FIT at +0x9EE000
#   $FIRMWARE_NAME_FULL    a copy of mtd2.bin
#   SHA256SUMS
# stageA (FIT with the stock bytes around it) needs the stock flash dump: see
# board/hisilicon/stage-a.py.
set -eu

BINARIES_DIR="${1:?usage: post-image.sh <images dir>}"
HOST_DIR="${HOST_DIR:?}"
MKIMAGE="$HOST_DIR/bin/mkimage"

MTD2_SIZE=$((0xDA0000))
FIT_OFF=$((0x9EE000))
# The stock squashfs ended at 0x9ED988; keep the same bound so the FIT is found
# whether U-Boot looks at a fixed offset or "after the squashfs, 4K aligned".
SQUASHFS_MAX=$((0x9ED988))
ALIGN=65536

fail() {
	echo "board/hisilicon/post-image.sh: $*" >&2
	exit 1
}

cd "$BINARIES_DIR"
for f in zImage hi3516cv610-demb.dtb rootfs.squashfs; do
	[ -f "$f" ] || fail "$f not found in $BINARIES_DIR"
done
[ -x "$MKIMAGE" ] || fail "$MKIMAGE not found (host-uboot-tools)"

# The ITS file's /incbin/ paths are relative to the directory dtc runs in.
# shortcut: this Buildroot's host mkimage is built with an empty MKIMAGE_DTC,
# so `mkimage -f` runs " -I dts ..." and fails. dtc compiles the ITS itself,
# which is the first half of mkimage -f. The ITS has no hash nodes, so the
# only thing mkimage would add is the root timestamp: it goes into the ITS copy
# here, and mkimage -l checks the result. Go back to
# `mkimage -f kernel.its kernel.fit` once the host mkimage is fixed.
DTC="$HOST_DIR/bin/dtc"
[ -x "$DTC" ] || fail "$DTC not found (host-dtc)"
ts=${SOURCE_DATE_EPOCH:-$(date +%s)}
sed "s|^\t#address-cells = <1>;|\ttimestamp = <$ts>;\n\t#address-cells = <1>;|" \
	"${BR2_EXTERNAL_THINGINO_PATH:?}/board/hisilicon/kernel.its" >kernel.its
grep -q "timestamp = <$ts>;" kernel.its || fail "could not stamp kernel.its"
"$DTC" -I dts -O dtb -p 500 -o kernel.fit kernel.its
"$MKIMAGE" -l kernel.fit

fit_size=$(wc -c <kernel.fit)
sq_size=$(wc -c <rootfs.squashfs)
[ "$sq_size" -le "$SQUASHFS_MAX" ] ||
	fail "rootfs.squashfs is $sq_size bytes, over the $SQUASHFS_MAX the FIT slot leaves"
[ $((FIT_OFF + fit_size)) -le "$MTD2_SIZE" ] ||
	fail "kernel.fit is $fit_size bytes, past the end of the rootfs partition"

# squashfs, 0xFF-padded to a 64K multiple (the erase size of this flash)
pad=$(((ALIGN - sq_size % ALIGN) % ALIGN))
cp rootfs.squashfs stageB_rootfs.bin
[ "$pad" -eq 0 ] || head -c "$pad" /dev/zero | tr '\0' '\377' >>stageB_rootfs.bin

# whole rootfs partition: 0xFF everywhere, squashfs at 0, zeros up to the FIT as
# the stock image has, FIT at +0x9EE000
tmp=mtd2.bin.tmp
head -c "$MTD2_SIZE" /dev/zero | tr '\0' '\377' >"$tmp"
dd if=/dev/zero of="$tmp" bs=1 seek="$sq_size" count=$((FIT_OFF - sq_size)) conv=notrunc 2>/dev/null
dd if=rootfs.squashfs of="$tmp" bs=65536 conv=notrunc 2>/dev/null
dd if=kernel.fit of="$tmp" bs=1 seek="$FIT_OFF" conv=notrunc 2>/dev/null
mv "$tmp" mtd2.bin
[ "$(wc -c <mtd2.bin)" -eq "$MTD2_SIZE" ] || fail "mtd2.bin is not $MTD2_SIZE bytes"
cp mtd2.bin "${FIRMWARE_NAME_FULL:-thingino-hisilicon.bin}"

sha256sum kernel.fit stageB_rootfs.bin mtd2.bin >SHA256SUMS
echo "HiSilicon images in $BINARIES_DIR:"
echo "  squashfs $sq_size bytes at flash 0x50000 (stageB $(wc -c <stageB_rootfs.bin) bytes)"
echo "  FIT $fit_size bytes at flash 0xA3E000"
cat SHA256SUMS
