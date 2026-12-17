# U-Boot for Samsung Galaxy Note II LTE (GT-N7105 / t0lte)

Board files, chainload defconfig and build tooling for the Galaxy Note II LTE
(Exynos 4412, 2 GB RAM) based on
[fourkbomb/u-boot](https://github.com/fourkbomb/u-boot) `midas-2020.01`
(commit `d78ae52c`).

The chainload image lets Samsung S-Boot load U-Boot as the "kernel" of an
Android boot image placed in the RECOVERY partition. S-Boot already initializes
clocks and DRAM; this configuration links U-Boot at `0x40008000`, skips the DRAM
probe, enters USB fastboot, and does **not** touch `mmcblk0boot0`/eMMC boot
partitions.

## Files

* `board/samsung/midas/` — N7100/N7105/midas board support and detection.
* `board/samsung/common/board.c` — chainload DRAM initialization handling.
* `configs/midas_chain_defconfig` — chainload U-Boot configuration.
* `include/configs/midas.h` — chainload environment; no eMMC update commands.
* `arch/arm/dts/exynos4412-n7105.dts` — N7105 U-Boot device tree.
* `uboot-midas-chainload.patch` — complete diff against fourkbomb/u-boot
  `midas-2020.01` (includes toolchain fixes for modern GCC).
* `build-uboot-chain.sh` — applies the patch, builds U-Boot and wraps
  `u-boot.bin` in an Android boot image with no ramdisk.
* `prebuilt/uboot-chain-recovery.img` — built chainload image for RECOVERY.

## Build

```bash
CROSS_COMPILE=/path/to/arm-none-eabi-/bin/arm-none-eabi- \
  build-uboot-chain.sh /path/to/fourkbomb-u-boot out
```

Requires `mkbootimg` (`MKBOOTIMG=/path/to/mkbootimg`).

## Flash / test

Only write the RECOVERY partition (8 MiB), never the eMMC bootloader:

```bash
heimdall flash --RECOVERY prebuilt/uboot-chain-recovery.img
```

Boot with Power + Home + Volume Up. U-Boot enumerates on USB as `18d1:4ee7`
and enters fastboot. Fastboot flash/erase is compiled out, so it can only boot
images from RAM:

```bash
fastboot devices
fastboot boot recovery.img
```

Notes:
* Chainload U-Boot has no Note2 DSI panel driver yet; use USB fastboot/logs.
* `fastboot boot` accepts an Android boot image (kernel, optional ramdisk).
* The prebuilt image SHA-256 is `18da6982ecb7da94232f37b3ddc8efe4c4be149d1b8a5148d6a042de5f591ad8`.
