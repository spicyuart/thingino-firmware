WIFI_WS73V100_SITE_METHOD = git
WIFI_WS73V100_SITE = https://github.com/gtxaspec/ws73v100-wifi
WIFI_WS73V100_SITE_BRANCH = main
WIFI_WS73V100_VERSION = 0de1ca2f4f9947ffa64ff82b2c975673e35a94b6

WIFI_WS73V100_LICENSE = GPL-2.0

WS73V100_MODULE_NAME = ws73v100
WS73V100_MODULE_OPTS =

# On HiSilicon the module tree is /lib/modules/<kernel release>: KERNEL_VERSION
# there is the series (5.10), not the release (5.10.221) modprobe looks for.
ifeq ($(BR2_SOC_VENDOR_HISILICON),y)
WIFI_WS73V100_MODDIR = $(LINUX_VERSION_PROBED)
else
WIFI_WS73V100_MODDIR = $(KERNEL_VERSION)$(call qstrip,$(LINUX_CONFIG_LOCALVERSION))
endif

define WIFI_WS73V100_CONFIGURE_OPTIONS
	# Configure build environment
	sed -i 's|^WSCFG_KERNEL_DIR=.*|WSCFG_KERNEL_DIR=$(LINUX_DIR)|' $(@D)/build/config/ws73_default.config
	sed -i 's|^WSCFG_CROSS_COMPILE=.*|WSCFG_CROSS_COMPILE=$(TARGET_CROSS)|' $(@D)/build/config/ws73_default.config
	sed -i 's|^WSCFG_ARCH_NAME=.*|WSCFG_ARCH_NAME=$(KERNEL_ARCH)|' $(@D)/build/config/ws73_default.config
	sed -i 's|^WSCFG_ARCH_ARM=.*|WSCFG_ARCH_ARM=n|' $(@D)/build/config/ws73_default.config
	# Configure bus interface
	$(if $(BR2_PACKAGE_WIFI_WS73V100_USB), \
		sed -i 's/^WSCFG_BUS_SDIO=.*/WSCFG_BUS_SDIO=n/' $(@D)/build/config/ws73_default.config && \
		sed -i 's/^# WSCFG_BUS_USB is not set/WSCFG_BUS_USB=y/' $(@D)/build/config/ws73_default.config, \
		$(if $(BR2_PACKAGE_WIFI_WS73V100_SDIO), \
			sed -i 's/^WSCFG_BUS_SDIO=.*/WSCFG_BUS_SDIO=y/' $(@D)/build/config/ws73_default.config && \
			sed -i 's/^WSCFG_BUS_USB=.*/WSCFG_BUS_USB=n/' $(@D)/build/config/ws73_default.config))
	# Configure firmware and config file paths
	sed -i 's|^CONFIG_FIRMWARE_BIN_PATH=.*|CONFIG_FIRMWARE_BIN_PATH="/usr/lib/firmware/ws73.bin"|' $(@D)/build/config/ws73_default.config
	sed -i 's|^CONFIG_FIRMWARE_WIFICALI_PATH=.*|CONFIG_FIRMWARE_WIFICALI_PATH="/usr/lib/firmware/wifi_cali.bin"|' $(@D)/build/config/ws73_default.config
	sed -i 's|^CONFIG_FIRMWARE_BSLECALI_PATH=.*|CONFIG_FIRMWARE_BSLECALI_PATH="/usr/lib/firmware/btc_cali.bin"|' $(@D)/build/config/ws73_default.config
	sed -i 's|^CONFIG_FIRMWARE_WOW_PATH=.*|CONFIG_FIRMWARE_WOW_PATH="/usr/lib/firmware/wow.bin"|' $(@D)/build/config/ws73_default.config
	sed -i 's|^CONFIG_INI_FILE_PATH=.*|CONFIG_INI_FILE_PATH="/usr/share/wifi/ws73_cfg.ini"|' $(@D)/build/config/ws73_default.config
endef

# HiSilicon Hi3516CV610 (Ruision HQ-X06): the WS73 hangs off the SoC's USB host,
# and the chip's power/reset line is host GPIO 0, active low. An index of -1
# (the driver's default) skips power control and the chip never comes up.
# _PRE_WLAN_WIRELESS_EXT pulls in the wext scan code, which needs
# CONFIG_CFG80211_WEXT; the family kernel has cfg80211 without it and
# wpa_supplicant talks nl80211.
define WIFI_WS73V100_CONFIGURE_HISILICON
	sed -i 's|^WSCFG_ARCH_ARM=.*|WSCFG_ARCH_ARM=y|' $(@D)/build/config/ws73_default.config
	sed -i 's|^WSCFG_KERNEL_DIR=.*|WSCFG_KERNEL_DIR="$(LINUX_DIR)"|' $(@D)/build/config/ws73_default.config
	sed -i 's|^WSCFG_CROSS_COMPILE=.*|WSCFG_CROSS_COMPILE="$(TARGET_CROSS)"|' $(@D)/build/config/ws73_default.config
	sed -i 's|^_PRE_WLAN_WIRELESS_EXT=y|# _PRE_WLAN_WIRELESS_EXT is not set|' $(@D)/build/config/ws73_default.config
	sed -i 's|^CONFIG_INI_HOST_GPIO=.*|CONFIG_INI_HOST_GPIO=0|' $(@D)/build/config/ws73_default.config
	sed -i 's|^CONFIG_INI_HOST_GPIO_POWER_ON_LEVEL=.*|CONFIG_INI_HOST_GPIO_POWER_ON_LEVEL=0|' $(@D)/build/config/ws73_default.config
endef
# The ini is what the driver reads at run time: set the power line there too
# (power_gpio_idx=0, power_on_level=0, the values proven on the HQ-X06 -- the
# driver's -1 kills Wi-Fi), and fail the build if the ini does not say so.
define WIFI_WS73V100_INI_HISILICON
	sed -i -e 's|^power_gpio_idx=.*|power_gpio_idx=0|' -e 's|^power_on_level=.*|power_on_level=0|' \
		$(TARGET_DIR)/usr/share/wifi/ws73_cfg.ini
	grep -q '^power_gpio_idx=0$$' $(TARGET_DIR)/usr/share/wifi/ws73_cfg.ini
	grep -q '^power_on_level=0$$' $(TARGET_DIR)/usr/share/wifi/ws73_cfg.ini
endef

WIFI_WS73V100_PRE_BUILD_HOOKS += WIFI_WS73V100_CONFIGURE_OPTIONS
ifeq ($(BR2_SOC_VENDOR_HISILICON),y)
WIFI_WS73V100_PRE_BUILD_HOOKS += WIFI_WS73V100_CONFIGURE_HISILICON
endif

ifneq ($(BR2_SOC_VENDOR_HISILICON),y)
define WIFI_WS73V100_LINUX_CONFIG_FIXUPS
	$(call KCONFIG_ENABLE_OPT,CONFIG_WLAN)
	$(call KCONFIG_ENABLE_OPT,CONFIG_WIRELESS)
	$(call KCONFIG_ENABLE_OPT,CONFIG_WIRELESS_EXT)
	$(call KCONFIG_ENABLE_OPT,CONFIG_WEXT_CORE)
	$(call KCONFIG_ENABLE_OPT,CONFIG_WEXT_PROC)
	$(call KCONFIG_ENABLE_OPT,CONFIG_WEXT_PRIV)
	$(call KCONFIG_SET_OPT,CONFIG_CFG80211,y)
	$(call KCONFIG_SET_OPT,CONFIG_MAC80211,y)
	$(call KCONFIG_ENABLE_OPT,CONFIG_MAC80211_RC_MINSTREL)
	$(call KCONFIG_ENABLE_OPT,CONFIG_MAC80211_RC_MINSTREL_HT)
	$(call KCONFIG_ENABLE_OPT,CONFIG_MAC80211_RC_DEFAULT_MINSTREL)
	$(call KCONFIG_SET_OPT,CONFIG_MAC80211_RC_DEFAULT,"minstrel_ht")
endef
endif

define WIFI_WS73V100_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) platform wifi -C $(@D)
endef

LINUX_CONFIG_LOCALVERSION = $(shell awk -F "=" '/^CONFIG_LOCALVERSION=/ {print $$2}' $(BR2_LINUX_KERNEL_CUSTOM_CONFIG_FILE))

define WIFI_WS73V100_INSTALL_CONFIGS
	$(INSTALL) -m 0755 -d $(TARGET_DIR)/usr/lib/modules/$(WIFI_WS73V100_MODDIR)
	touch $(TARGET_DIR)/usr/lib/modules/$(WIFI_WS73V100_MODDIR)/modules.builtin.modinfo

	$(INSTALL) -m 0755 -d $(TARGET_DIR)/usr/share/wifi
	$(INSTALL) -D -m 0644 $(@D)/output/bin/ws73_cfg.ini \
		$(TARGET_DIR)/usr/share/wifi/ws73_cfg.ini

	$(INSTALL) -m 0755 -d $(TARGET_DIR)/usr/lib/firmware
	$(INSTALL) -D -m 0644 $(@D)/firmware/us/*.bin \
		$(TARGET_DIR)/usr/lib/firmware
	$(if $(BR2_SOC_VENDOR_HISILICON),$(WIFI_WS73V100_INI_HISILICON))
endef

WIFI_WS73V100_POST_INSTALL_TARGET_HOOKS += WIFI_WS73V100_INSTALL_CONFIGS

define WIFI_WS73V100_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/output/bin/ws73v100.ko \
		$(TARGET_DIR)/usr/lib/modules/$(WIFI_WS73V100_MODDIR)/extra/ws73v100.ko

	$(INSTALL) -D -m 0755 $(@D)/output/bin/ws73v100_plat.ko \
		$(TARGET_DIR)/usr/lib/modules/$(WIFI_WS73V100_MODDIR)/extra/ws73v100_plat.ko
endef

$(eval $(kernel-module))
$(eval $(generic-package))
