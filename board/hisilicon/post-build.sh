#!/bin/sh
#
# HiSilicon post-build step, run after scripts/rootfs_script.sh
# (configs/fragments/core-hisilicon.fragment lists both, this one last).
#
# rootfs_script.sh rewrites fw_env.config to "/dev/mtd1 0x0 0x10000" on NOR
# boards. Here mtd1 is the OEM U-Boot's own environment partition, which
# Linux must never write, so the vendor overlay's scratch-file config goes back
# and the scratch file is created.
set -eu

TARGET_DIR="${TARGET_DIR:-${1:-}}"
if [ -z "$TARGET_DIR" ]; then
	echo "board/hisilicon/post-build.sh: no target directory (TARGET_DIR is unset and no argument was given)" >&2
	exit 1
fi
SRC="${BR2_EXTERNAL_THINGINO_PATH:-${BR2_EXTERNAL:?}}/board/hisilicon/overlay/etc/fw_env.config"

cp "$SRC" "$TARGET_DIR/etc/fw_env.config"
if grep -q '^/dev/' "$TARGET_DIR/etc/fw_env.config"; then
	echo "board/hisilicon/post-build.sh: fw_env.config names a device" >&2
	exit 1
fi
dd if=/dev/zero of="$TARGET_DIR/etc/fw_env.dat" bs=65536 count=1 2>/dev/null
