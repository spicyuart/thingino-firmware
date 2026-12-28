################################################################################
#
# hisilicon-sdk
#
################################################################################

# The kernel side of the HiSilicon vendor stack, from OpenIPC's openhisilicon:
# a source mirror of the Hi3516CV610 SDK's OSAL, MMZ, sys_config and MIPI
# layers, with the MPP and ISP payloads as closed blobs relinked into open_*.ko.
# Pinned to the commit the OpenIPC hi3516cv6xx images are built from.
HISILICON_SDK_VERSION = 33dc600fe585bb3dca0d19f279afb03b0e6e85ed
HISILICON_SDK_SITE = $(call github,openipc,openhisilicon,$(HISILICON_SDK_VERSION))
HISILICON_SDK_LICENSE = GPL-3.0 (source), PROPRIETARY (relinked vendor blobs)
HISILICON_SDK_LICENSE_FILES = LICENSE
HISILICON_SDK_DEPENDENCIES = linux

# KREL is where the modules go on the target, and has to match what uname
# reports: the modules are built against this kernel and insmod checks vermagic.
HISILICON_SDK_KREL = $(LINUX_VERSION_PROBED)

# V5 is encode-only: no VO, TDE, HDMI or NNIE blobs exist for it. kernel/ builds
# first so pm_stub can read its Module.symvers (cmpi_register_module).
HISILICON_SDK_MODULE_SUBDIRS = kernel pm_stub
HISILICON_SDK_MODULE_MAKE_OPTS = \
	DISABLE_IST=1 \
	DISABLE_PM=1 \
	DISABLE_VO=1 \
	DISABLE_TDE=1 \
	CHIPARCH=$(SOC_FAMILY)

# open_pm_stub registers the PM module id so MPI sys init passes, without the
# vendor open_pm's core-voltage tuning, which freezes this board.
define HISILICON_SDK_COPY_PM_STUB
	mkdir -p $(@D)/pm_stub
	cp $(HISILICON_SDK_PKGDIR)/files/pm_stub/* $(@D)/pm_stub/
endef
HISILICON_SDK_POST_PATCH_HOOKS += HISILICON_SDK_COPY_PM_STUB

# Sensor libraries, built from the SDK's sensor sources. One is chosen at run
# time from the camera's sensor name; every one the family has is installed.
define HISILICON_SDK_BUILD_CMDS
	$(MAKE) $(TARGET_CONFIGURE_OPTS) CHIPARCH=$(SOC_FAMILY) SDK_CODE=0x3516C610 \
		-C $(@D)/libraries all
endef

HISILICON_SDK_KMOD = $(TARGET_DIR)/lib/modules/$(HISILICON_SDK_KREL)/hisilicon

# open_pm.ko is not installed at all: loading it freezes the HQ-X06, and a
# module that is not there cannot be loaded by mistake (modprobe, an alias).
# --strip-unneeded keeps every symbol a relocation or __ksymtab needs; the rest
# is dead weight on a NOR part.
define HISILICON_SDK_INSTALL_TARGET_CMDS
	$(INSTALL) -m 755 -d $(HISILICON_SDK_KMOD)
	for ko in $(@D)/kernel/open_*.ko $(@D)/pm_stub/open_pm_stub.ko; do \
		[ -f $${ko} ] || continue; \
		[ "$${ko##*/}" = open_pm.ko ] && continue; \
		$(TARGET_STRIP) --strip-unneeded --remove-section=.comment --remove-section=.note $${ko}; \
		$(INSTALL) -m 644 -t $(HISILICON_SDK_KMOD) $${ko} || exit 1; \
	done
	$(INSTALL) -m 755 -d $(TARGET_DIR)/usr/lib/sensors
	for so in $$(find $(@D)/libraries/sensor/$(SOC_FAMILY) -name 'libsns_*.so'); do \
		$(INSTALL) -m 644 -t $(TARGET_DIR)/usr/lib/sensors $${so} || exit 1; \
	done
	$(INSTALL) -D -m 0755 $(HISILICON_SDK_PKGDIR)/files/S70hisilicon-mpp \
		$(TARGET_DIR)/etc/init.d/S70hisilicon-mpp
	printf 'SENSOR=%s\nBOARD=dmeb_qfn\n' "$(SENSOR_1_MODEL)" \
		>$(TARGET_DIR)/etc/hisilicon-mpp.conf
endef

$(eval $(kernel-module))

# The kernel-module install drops a second copy of every open_*.ko in extra/;
# modules.dep has to name the hisilicon/ ones, so wipe the copies and depmod
# again. With per-package directories the module tree is merged in first.
define HISILICON_SDK_FINALIZE_MODULES
	$(if $(BR2_PER_PACKAGE_DIRECTORIES),rsync -a $(PER_PACKAGE_DIR)/hisilicon-sdk/target/lib/modules/ $(TARGET_DIR)/lib/modules/)
	rm -rf $(TARGET_DIR)/lib/modules/*/extra/open_*.ko
	rm -f $(TARGET_DIR)/lib/modules/*/hisilicon/open_pm.ko
	$(LINUX_RUN_DEPMOD)
endef
HISILICON_SDK_TARGET_FINALIZE_HOOKS += HISILICON_SDK_FINALIZE_MODULES

$(eval $(generic-package))
