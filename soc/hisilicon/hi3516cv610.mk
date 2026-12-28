# HiSilicon Hi3516CV6xx family (V5 MPP: Hi3516CV610 / Hi3516CV608). Included for
# every board; the filter limits it to this family's models.
ifneq ($(filter $(SOC_MODEL),hi3516cv610),)

# ARMv7 Cortex-A7, softfp. The toolchain is the CI one for this family,
# toolchain_cortex_a7_softfp_musl_gcc16, found by TOOLCHAIN_SOC_TAG. SOC_ARCH
# stays cortex_a7; the tag carries the float ABI, so it does not collide with
# the hard-float uClibc cortex_a7 toolchain.
SOC_ARCH   := cortex_a7
SOC_TOOLCHAIN_TAG := cortex_a7_softfp
SOC_FAMILY := hi3516cv6xx
SOC_RAM_MB := 64

# No SOC_UBOOT / SOC_UBOOT_BIN: this vendor does not use BR2_TARGET_UBOOT. The
# OEM U-Boot (and its DDR training table) stays in flash; nothing here writes
# mtd0, mtd1 or the devinfo partition.

# The kernel (OpenIPC's 5.10.221 hi3516cv6xx tree, pinned) is named in
# kernels/hisilicon.mk.

# The vendor MPP blobs in openhisilicon are built for this kernel release.
HISILICON_KREL := 5.10.221
export HISILICON_KREL

endif
