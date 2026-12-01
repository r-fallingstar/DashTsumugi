################################################################################
# DashTsumugi
################################################################################
DASHTSUMUGI_VERSION = 0.0.1
DASHTSUMUGI_SITE = $(BR2_EXTERNAL_DASHTSUMUGI_PATH)/../..
DASHTSUMUGI_SITE_METHOD = local
DASHTSUMUGI_LICENSE = GPL-3.0-only
DASHTSUMUGI_LICENSE_FILES = LICENSE
DASHTSUMUGI_CONF_OPTS = -DBUILD_TESTING=OFF
define DASHTSUMUGI_INSTALL_INIT_SYSV
	$(INSTALL) -D -m 0755 $(BR2_EXTERNAL_DASHTSUMUGI_PATH)/package/dashtsumugi/S05dashtsumugi-cpufreq $(TARGET_DIR)/etc/init.d/S05dashtsumugi-cpufreq
	$(INSTALL) -D -m 0755 $(BR2_EXTERNAL_DASHTSUMUGI_PATH)/package/dashtsumugi/S99dashtsumugi $(TARGET_DIR)/etc/init.d/S99dashtsumugi
endef

DASHTSUMUGI_DEV_FILES = $(BR2_EXTERNAL_DASHTSUMUGI_PATH)/package/dashtsumugi/dev
ifeq ($(BR2_PACKAGE_DASHTSUMUGI_DEV),y)
define DASHTSUMUGI_INSTALL_DEV_FILES
	$(INSTALL) -D -m 0755 $(DASHTSUMUGI_DEV_FILES)/S30dashtsumugi-bootcfg $(TARGET_DIR)/etc/init.d/S30dashtsumugi-bootcfg
	$(INSTALL) -D -m 0755 $(DASHTSUMUGI_DEV_FILES)/S41dashtsumugi-net $(TARGET_DIR)/etc/init.d/S41dashtsumugi-net
	$(INSTALL) -D -m 0755 $(DASHTSUMUGI_DEV_FILES)/announce-ip $(TARGET_DIR)/usr/libexec/dashtsumugi/announce-ip
	$(INSTALL) -D -m 0644 $(DASHTSUMUGI_DEV_FILES)/dropbear.default $(TARGET_DIR)/etc/default/dropbear
	$(INSTALL) -D -m 0644 $(DASHTSUMUGI_DEV_FILES)/brcmfmac.conf $(TARGET_DIR)/etc/modprobe.d/brcmfmac.conf
	# SSH host keys live on /data so they survive A/B updates.
	rm -rf $(TARGET_DIR)/etc/dropbear
	ln -s /data/dropbear $(TARGET_DIR)/etc/dropbear
endef
DASHTSUMUGI_POST_INSTALL_TARGET_HOOKS += DASHTSUMUGI_INSTALL_DEV_FILES
# Replace the /etc/dropbear link that the dropbear package installs.
DASHTSUMUGI_DEPENDENCIES += dropbear
# Example settings file on the FAT boot partition, editable from any PC.
DASHTSUMUGI_INSTALL_IMAGES = YES
DASHTSUMUGI_DEPENDENCIES += rpi-firmware
define DASHTSUMUGI_INSTALL_IMAGES_CMDS
	$(INSTALL) -D -m 0644 $(DASHTSUMUGI_DEV_FILES)/dashtsumugi-dev.txt.example $(BINARIES_DIR)/rpi-firmware/dashtsumugi-dev.txt.example
endef
endif

ifeq ($(BR2_PACKAGE_DASHTSUMUGI_BENCH),y)
define DASHTSUMUGI_INSTALL_BENCH
	$(INSTALL) -D -m 0755 $(DASHTSUMUGI_DEV_FILES)/dashtsumugi-bench $(TARGET_DIR)/usr/bin/dashtsumugi-bench
endef
DASHTSUMUGI_POST_INSTALL_TARGET_HOOKS += DASHTSUMUGI_INSTALL_BENCH
endif

DASHTSUMUGI_RAUC_FILES = $(BR2_EXTERNAL_DASHTSUMUGI_PATH)/package/dashtsumugi/rauc
ifeq ($(BR2_PACKAGE_RAUC),y)
DASHTSUMUGI_DEPENDENCIES += rauc uboot-tools
define DASHTSUMUGI_INSTALL_RAUC_FILES
	$(INSTALL) -D -m 0644 $(DASHTSUMUGI_RAUC_FILES)/system.conf $(TARGET_DIR)/etc/rauc/system.conf
	$(INSTALL) -D -m 0644 $(DASHTSUMUGI_RAUC_FILES)/fw_env.config $(TARGET_DIR)/etc/fw_env.config
	$(INSTALL) -D -m 0755 $(DASHTSUMUGI_RAUC_FILES)/S01dashtsumugi-data $(TARGET_DIR)/etc/init.d/S01dashtsumugi-data
endef
DASHTSUMUGI_POST_INSTALL_TARGET_HOOKS += DASHTSUMUGI_INSTALL_RAUC_FILES
endif

$(eval $(cmake-package))
