#!/bin/bash
# Build a chainloadable U-Boot for the Galaxy Note II LTE (GT-N7105) from the
# fourkbomb/u-boot midas-2020.01 tree and package it as an Android boot image
# for the RECOVERY partition (no eMMC bootloader/boot0 writes).
#
# S-Boot loads the boot image's "kernel" at 0x40008000 and jumps there. The
# midas_chain_defconfig links U-Boot at 0x40008000, skips get_ram_size() (which
# would overwrite the running image at 0x40008000) and enters USB fastboot for
# bring-up. Nothing is written to the eMMC boot partitions.
#
# usage: [CROSS_COMPILE=...] [MKBOOTIMG=...] [UBOOT_BUILD=...] \
#        tools/build-uboot-chain.sh <u-boot-src> [outdir]
set -euo pipefail
R=$(realpath "$(dirname "$0")/..")
S=$(realpath "${1:?usage: build-uboot-chain.sh <u-boot-src> [outdir]}")
O=$(realpath -m "${2:-$R/out}")
CROSS_COMPILE=${CROSS_COMPILE:-arm-none-eabi-}
MKBOOTIMG=${MKBOOTIMG:-/home/brewmasters/Projects/n7105lin24/lineage/out/host/linux-x86/bin/mkbootimg}
B=${UBOOT_BUILD:-$O/.uboot-build}

command -v "${CROSS_COMPILE}gcc" >/dev/null || {
    echo "No ${CROSS_COMPILE}gcc in PATH; set CROSS_COMPILE to an ARM bare-metal toolchain" >&2
    exit 1
}
[ -x "$MKBOOTIMG" ] || { echo "No mkbootimg at $MKBOOTIMG (set MKBOOTIMG)" >&2; exit 1; }
[ -d "$S/board/samsung/midas" ] || { echo "$S is not the fourkbomb midas U-Boot tree" >&2; exit 1; }

if ! grep -q 'MIDAS_CHAINLOAD' "$S/board/samsung/midas/Kconfig"; then
    git -C "$S" apply "$R/tools/uboot-midas-chainload.patch"
fi

mkdir -p "$B" "$O"
make -C "$S" O="$B" CROSS_COMPILE="$CROSS_COMPILE" midas_chain_defconfig >/dev/null
make -C "$S" O="$B" CROSS_COMPILE="$CROSS_COMPILE" -j"${JOBS:-$(nproc)}"
[ -f "$B/u-boot.bin" ] || { echo "U-Boot build produced no u-boot.bin" >&2; exit 1; }

OUT=$O/uboot-chain-recovery.img
"$MKBOOTIMG" --kernel "$B/u-boot.bin" \
    --base 0x40000000 --kernel_offset 0x00008000 \
    --ramdisk_offset 0x02000000 --tags_offset 0x00000100 \
    --pagesize 2048 --header_version 0 --board n7105-chain \
    --output "$OUT"
echo "U-Boot chainload recovery image: $OUT ($(stat -c %s "$OUT") bytes)"
sha256sum "$OUT"
