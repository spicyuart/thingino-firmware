# Which kernel HiSilicon SoCs run: OpenIPC's hi3516cv6xx tree (5.10.221), which
# carries the vendor HiSilicon platform code and the cfg80211 stack the
# WS73 Wi-Fi driver needs. Pinned, because the open_*.ko modules from
# openhisilicon are built against it. The hash is the branch head of 2026-12-22,
# the tree the proven OpenIPC image on this board was built from (the later
# branch commits only add device tree overlays).
#
# The tree is a full kernel fork: Buildroot's git download would fetch every
# ref, so Makefile.targets takes the pinned commit's archive instead
# (KERNEL_TARBALL_URL), as it does for 7.4.

KERNEL_SITE := https://github.com/openipc/linux

ifeq ($(KERNEL_VERSION),)
KERNEL_VERSION := 5.10
endif

ifeq ($(KERNEL_VERSION),5.10)
ifeq ($(SOC_FAMILY),hi3516cv6xx)
KERNEL_BRANCH := hisilicon-hi3516cv6xx
KERNEL_HASH   := 251fd89f63948b5b42289f31ffa25a181f832f4d
endif
endif
